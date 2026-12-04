#!/usr/bin/env python3
"""Epic D sample data: tenants, leases on occupied units, maintenance requests.

Usage: python3 scripts/data/load_epic_d.py <org-alias>
Historical leases are loaded with the Bypass_Validation permission set assigned for the load only.
"""
import csv, datetime as dt, json, os, random, subprocess, sys

ORG = sys.argv[1] if len(sys.argv) > 1 else "nestora"
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "data")
rnd = random.Random(7)
TODAY = dt.date.today()
FIRST = ["Aditya", "Bhavana", "Chandru", "Dhanya", "Eshwar", "Farah", "Ganesh", "Hema", "Imran", "Janani",
         "Kiran", "Latha", "Mohan", "Nandini", "Omkar", "Padma", "Raghav", "Shalini", "Tarun", "Uma"]
LAST = ["Subramanian", "Venkatesh", "Joseph", "Fernandes", "Hegde", "Bhat", "Chopra", "Das", "Varma", "Prasad"]
REGION_OWNER = {"Chennai": "A", "Coimbatore": "A"}


def sf(*args, check=True):
    r = subprocess.run(["sf", *args, "--target-org", ORG, "--json"], capture_output=True, text=True)
    out = json.loads(r.stdout or "{}")
    if check and out.get("status", 1) != 0:
        raise SystemExit(f"sf {' '.join(args[:3])} failed: {out.get('message')}")
    return out.get("result", {})


def q(soql):
    return sf("data", "query", "--query", soql)["records"]


def write(name, rows):
    p = os.path.join(OUT, name)
    with open(p, "w", newline="") as f:
        wr = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
        wr.writeheader()
        wr.writerows(rows)
    return p


def bulk(kind, sobject, path):
    extra = ["--external-id", "Id"] if kind == "upsert" else []
    res = sf("data", kind, "bulk", "--sobject", sobject, "--file", path, "--wait", "15", *extra)
    print(f"  {kind:<7} {sobject:<24} processed {res.get('processedRecords')} failed {res.get('failedRecords')}")
    return res


def apex(code):
    p = os.path.join(OUT, "..", "scripts", "apex", "_tmp.apex")
    open(p, "w").write(code)
    try:
        sf("apex", "run", "--file", p)
    finally:
        os.remove(p)


# group members for notifications
apex("""
Map<String, Id> roleGroup = new Map<String, Id>();
for (Group g : [SELECT Id, Related.Name, RelatedId FROM Group WHERE Type = 'Role']) roleGroup.put(g.RelatedId, g.Id);
Map<String, Id> roles = new Map<String, Id>();
for (UserRole r : [SELECT Id, DeveloperName FROM UserRole]) roles.put(r.DeveloperName, r.Id);
Map<String, String> want = new Map<String, String>{'Flow_Admins' => 'Director_of_Operations', 'Regional_Managers' => 'Regional_Manager_South'};
List<GroupMember> add = new List<GroupMember>();
for (Group g : [SELECT Id, DeveloperName FROM Group WHERE DeveloperName IN :want.keySet()]) {
    Id member = roleGroup.get(roles.get(want.get(g.DeveloperName)));
    if ([SELECT COUNT() FROM GroupMember WHERE GroupId = :g.Id AND UserOrGroupId = :member] == 0) add.add(new GroupMember(GroupId = g.Id, UserOrGroupId = member));
}
insert add;
""")
print("Groups: Flow Admins and Regional Managers have their role members")

if q("SELECT Id FROM Lease__c LIMIT 1"):
    print("Leases already loaded; skipping lease load")
else:
    # more tenants so each lease has its own tenant
    tenants = []
    for i in range(90):
        fn, ln = FIRST[i % 20], LAST[(i * 3) % 10]
        tenants.append({"FirstName": fn, "LastName": ln, "Email": f"{fn.lower()}.{ln.lower()}{i + 100}@example.com",
                        "MobilePhone": f"+91 92000 {5000 + i:05d}", "Contact_Type__c": "Tenant",
                        "Occupation__c": rnd.choice(["Engineer", "Doctor", "Teacher", "Consultant", "Banker"])})
    print("Tenants")
    bulk("import", "Contact", write("tenants_epic_d.csv", tenants))

    tenant_ids = [r["Id"] for r in q("SELECT Id FROM Contact WHERE Contact_Type__c = 'Tenant' ORDER BY CreatedDate")]
    occupied = q("SELECT Id, Monthly_Rent__c, Property__r.City__c FROM Unit__c WHERE Status__c = 'Occupied' ORDER BY Unit_Code__c")
    rnd.shuffle(occupied)
    lease_units, extra = occupied[:len(tenant_ids)], occupied[len(tenant_ids):]
    user_a = q("SELECT Id FROM User WHERE Username LIKE 'nestora.usera.%@example.com'")[0]["Id"]
    leases = []
    for i, (u, t) in enumerate(zip(lease_units, tenant_ids)):
        if i < 6:      # ends in exactly 60 / 30 days -> renewal reminder demo
            end = TODAY + dt.timedelta(days=60 if i < 3 else 30)
        else:
            end = TODAY + dt.timedelta(days=rnd.randint(70, 330))
        start = end - dt.timedelta(days=364)
        row = {"Unit__c": u["Id"], "Tenant__c": t, "Start_Date__c": start.isoformat(), "End_Date__c": end.isoformat(),
               "Monthly_Rent__c": u["Monthly_Rent__c"], "Security_Deposit__c": u["Monthly_Rent__c"] * 2,
               "Status__c": "Active", "OwnerId": user_a if u["Property__r"]["City__c"] in REGION_OWNER else ""}
        leases.append(row)
    for r in leases:
        if not r["OwnerId"]:
            del r["OwnerId"]
    a_rows = [r for r in leases if "OwnerId" in r]
    other = [r for r in leases if "OwnerId" not in r]

    print("Leases (Bypass_Validation assigned for the load)")
    sf("org", "assign", "permset", "--name", "Bypass_Validation", check=False)
    try:
        if a_rows:
            bulk("import", "Lease__c", write("leases_chennai_region.csv", a_rows))
        bulk("import", "Lease__c", write("leases.csv", other))
    finally:
        apex("delete [SELECT Id FROM PermissionSetAssignment WHERE PermissionSet.Name = 'Bypass_Validation' "
             "AND AssigneeId = :UserInfo.getUserId()];")
        print("  Bypass_Validation removed again")

# occupied units with no active lease become vacant
leased = {r["Unit__c"] for r in q("SELECT Unit__c FROM Lease__c WHERE Status__c = 'Active'")}
extra = [u for u in q("SELECT Id FROM Unit__c WHERE Status__c = 'Occupied'") if u["Id"] not in leased]
if extra:
    print("Units without a lease -> Vacant")
    bulk("upsert", "Unit__c", write("units_vacant_fix.csv", [{"Id": u["Id"], "Status__c": "Vacant"} for u in extra]))

# maintenance requests
if not q("SELECT Id FROM Maintenance_Request__c LIMIT 1"):
    rows = q("SELECT Unit__c, Tenant__c FROM Lease__c WHERE Status__c = 'Active' LIMIT 200")
    cats = ["Plumbing", "Electrical", "Carpentry", "Painting", "Appliance", "Pest Control"]
    mrs = []
    for i in range(200):
        r = rows[i % len(rows)]
        cost = ""
        if i % 10 == 0:
            cost = rnd.choice([8000, 12000, 40000, 65000, 150000])
        mrs.append({"Unit__c": r["Unit__c"], "Tenant__c": r["Tenant__c"], "Category__c": rnd.choice(cats),
                    "Priority__c": rnd.choice(["High", "Medium", "Low", "Low"]), "Status__c": "New",
                    "Description__c": rnd.choice(["Leaking tap in kitchen", "Fan not working", "Door hinge broken",
                                                  "Wall damp patch", "Fridge not cooling", "Cockroach problem",
                                                  "Switchboard sparking", "Bathroom drain blocked"]),
                    "Estimated_Cost__c": cost})
    print("Maintenance requests (flows set due date and vendor)")
    bulk("import", "Maintenance_Request__c", write("maintenance_requests.csv", mrs))

print("\nCounts:")
for o, w_ in [("Contact", "Contact_Type__c = 'Tenant'"), ("Lease__c", ""), ("Maintenance_Request__c", ""),
              ("Maintenance_Request__c", "Vendor__c != null"), ("Maintenance_Request__c", "Due_Date__c != null"),
              ("Unit__c", "Status__c = 'Occupied'"), ("Flow_Error_Log__c", "")]:
    where = f" WHERE {w_}" if w_ else ""
    print(f"  {o:<24}{w_:<28}", sf("data", "query", "--query", f"SELECT COUNT() FROM {o}{where}")["totalSize"])
