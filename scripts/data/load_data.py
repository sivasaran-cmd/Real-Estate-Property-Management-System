#!/usr/bin/env python3
"""Generate and load Nestora sample data (Epic B.5).

Usage: python3 scripts/data/load_data.py <org-alias>
Writes CSVs to data/ and loads them with the Bulk API (same API Data Loader uses).
Units are upserted on the External ID Unit_Code__c, so running it twice updates instead of duplicating.
"""
import csv, json, os, random, subprocess, sys

ORG = sys.argv[1] if len(sys.argv) > 1 else "nestora"
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "data")
os.makedirs(OUT, exist_ok=True)
rnd = random.Random(42)

CITIES = {"Chennai": ["Anna Nagar", "Velachery", "OMR", "Adyar", "T Nagar"],
          "Coimbatore": ["RS Puram", "Peelamedu", "Saibaba Colony"],
          "Bengaluru": ["Whitefield", "Koramangala", "HSR Layout", "Indiranagar", "Hebbal"],
          "Mysuru": ["Vijayanagar", "Kuvempunagar"],
          "Hyderabad": ["Gachibowli", "Madhapur", "Kondapur", "Banjara Hills"],
          "Warangal": ["Hanamkonda", "Kazipet"]}
PIN = {"Chennai": "600", "Coimbatore": "641", "Bengaluru": "560", "Mysuru": "570", "Hyderabad": "500",
       "Warangal": "506"}
FIRST = ["Arjun", "Priya", "Karthik", "Divya", "Rahul", "Sneha", "Vikram", "Anjali", "Suresh", "Meera", "Ravi",
         "Lakshmi", "Naveen", "Kavya", "Ajay", "Pooja", "Manoj", "Deepa", "Sanjay", "Harini"]
LAST = ["Iyer", "Reddy", "Nair", "Rao", "Sharma", "Menon", "Krishnan", "Gupta", "Pillai", "Shetty", "Naidu",
        "Kumar"]
JOBS = ["Software Engineer", "Doctor", "Teacher", "Accountant", "Designer", "Sales Manager", "Student",
        "Business Owner", "Analyst", "Nurse"]


def sf(*args):
    r = subprocess.run(["sf", *args, "--target-org", ORG, "--json"], capture_output=True, text=True)
    out = json.loads(r.stdout or "{}")
    if out.get("status", 1) != 0:
        raise SystemExit(f"sf {' '.join(args)} failed: {out.get('message')}")
    return out["result"]


def query(soql):
    return sf("data", "query", "--query", soql)["records"]


def write(name, rows):
    path = os.path.join(OUT, name)
    with open(path, "w", newline="") as f:
        wr = csv.DictWriter(f, fieldnames=list(rows[0].keys()), lineterminator="\n")
        wr.writeheader()
        wr.writerows(rows)
    return path


def load(sobject, path, upsert_key=None):
    if upsert_key:
        res = sf("data", "upsert", "bulk", "--sobject", sobject, "--file", path, "--external-id", upsert_key,
                 "--wait", "10")
    else:
        res = sf("data", "import", "bulk", "--sobject", sobject, "--file", path, "--wait", "10")
    ok = res.get("processedRecords", 0) - res.get("failedRecords", 0)
    print(f"  {sobject:<20} {os.path.basename(path):<22} processed {res.get('processedRecords')}"
          f"  ok {ok}  failed {res.get('failedRecords')}")
    return res


def ids(soql, key):
    return {r[key]: r["Id"] for r in query(soql)}


print("Record types")
rt = ids("SELECT Id, DeveloperName FROM RecordType WHERE SobjectType = 'Account'", "DeveloperName")

# ------------------------------------------------------------------ accounts (owners + vendors)
existing = {r["Name"] for r in query("SELECT Name FROM Account WHERE RecordType.DeveloperName IN ('Owner','Vendor')")}
owners = [{"Name": n, "RecordTypeId": rt["Owner"], "Phone": f"+91 98400 {1000 + i:05d}",
           "Owner_Bank_Account__c": f"XXXX-XXXX-{4100 + i}"}
          for i, n in enumerate(["Sri Lakshmi Estates", "Coromandel Realty", "Deccan Homes Trust",
                                 "Kaveri Properties", "Nilgiri Holdings", "Charminar Estates",
                                 "Malabar Living", "Brindavan Realtors"])]
cats = ["Plumbing", "Electrical", "Carpentry", "Painting", "Appliance", "Pest Control"]
vendors = []
for i, city in enumerate(list(CITIES) * 2):
    cat = cats[i % len(cats)]
    vendors.append({"Name": f"{city} {cat} Services", "RecordTypeId": rt["Vendor"],
                    "Phone": f"+91 99000 {2000 + i:05d}", "Service_Category__c": cat, "Service_City__c": city,
                    "Vendor_Rating__c": rnd.choice([3, 3.5, 4, 4.5, 5]), "Active_Vendor__c": "true"})
new_acc = [a for a in owners + vendors if a["Name"] not in existing]
print("Accounts")
if new_acc:
    load("Account", write("accounts.csv", [{k: a.get(k, "") for k in
                                           ["Name", "RecordTypeId", "Phone", "Owner_Bank_Account__c",
                                            "Service_Category__c", "Service_City__c", "Vendor_Rating__c",
                                            "Active_Vendor__c"]} for a in new_acc]))
owner_ids = list(ids("SELECT Id, Name FROM Account WHERE RecordType.DeveloperName = 'Owner'", "Name").values())

# ------------------------------------------------------------------ contacts (tenants) - Data Import Wizard file
contacts = []
for i in range(60):
    fn, ln = FIRST[i % len(FIRST)], LAST[(i * 7) % len(LAST)]
    contacts.append({"FirstName": fn, "LastName": f"{ln}", "Email": f"{fn.lower()}.{ln.lower()}{i}@example.com",
                     "MobilePhone": f"+91 90000 {3000 + i:05d}", "Contact_Type__c": "Tenant",
                     "Occupation__c": rnd.choice(JOBS),
                     "Emergency_Contact_Phone__c": f"+91 91000 {4000 + i:05d}",
                     "MailingCity": rnd.choice(list(CITIES))})
print("Contacts")
have = {r["Email"] for r in query("SELECT Email FROM Contact WHERE Email LIKE '%@example.com'")}
todo = [c for c in contacts if c["Email"] not in have]
write("tenants_import_wizard.csv", contacts)
if todo:
    load("Contact", write("tenants_new.csv", todo))

# ------------------------------------------------------------------ amenities - Data Import Wizard file
AMEN = [("Covered Car Parking", "Parking"), ("Two-Wheeler Parking", "Parking"), ("EV Charging", "Parking"),
        ("Visitor Parking", "Parking"), ("Gym", "Fitness"), ("Yoga Deck", "Fitness"), ("Jogging Track", "Fitness"),
        ("Swimming Pool", "Recreation"), ("Clubhouse", "Recreation"), ("Kids Play Area", "Recreation"),
        ("Indoor Games Room", "Recreation"), ("Party Hall", "Recreation"), ("Landscaped Garden", "Recreation"),
        ("Power Backup", "Utility"), ("Lift", "Utility"), ("Piped Gas", "Utility"),
        ("Rainwater Harvesting", "Utility"), ("Water Softener", "Utility"), ("Solar Water Heater", "Utility"),
        ("24x7 Security", "Security"), ("CCTV", "Security"), ("Intercom", "Security"),
        ("Gated Community", "Security"), ("Fire Safety System", "Security"), ("Video Door Phone", "Security")]
amen = [{"Name": n, "Amenity_Type__c": t, "Description__c": f"{n} available to residents"} for n, t in AMEN]
print("Amenities")
have = {r["Name"] for r in query("SELECT Name FROM Amenity__c")}
write("amenities_import_wizard.csv", amen)
todo = [a for a in amen if a["Name"] not in have]
if todo:
    load("Amenity__c", write("amenities_new.csv", todo))

# ------------------------------------------------------------------ properties
PREFIX = ["Nestora", "Green", "Lotus", "Palm", "Silver Oak", "Sapphire", "Emerald", "Royal", "Sunrise", "Lake View"]
SUFFIX = ["Residency", "Heights", "Enclave", "Towers", "Apartments", "Gardens", "Square", "Plaza"]
props, seen = [], set()
city_list = [c for c in CITIES for _ in range(len(CITIES[c]) + 3)]
while len(props) < 45:
    city = rnd.choice(city_list)
    area = rnd.choice(CITIES[city])
    name = f"{rnd.choice(PREFIX)} {rnd.choice(SUFFIX)} {area}"
    if name in seen:
        continue
    seen.add(name)
    ptype = rnd.choices(["Residential", "Commercial", "Mixed Use"], [7, 2, 1])[0]
    props.append({"Name": name, "Region__c": "South", "City__c": city, "Property_Type__c": ptype,
                  "Street__c": f"{rnd.randint(1, 250)}, {area} Main Road",
                  "Pin_Code__c": f"{PIN[city]}{rnd.randint(1, 99):03d}", "Year_Built__c": rnd.randint(1998, 2025),
                  "Owner__c": rnd.choice(owner_ids)})
print("Properties")
have = {r["Name"] for r in query("SELECT Name FROM Property__c")}
todo = [p for p in props if p["Name"] not in have]
if todo:
    load("Property__c", write("properties.csv", todo))
prop_rows = query("SELECT Id, Name, City__c, Property_Type__c FROM Property__c ORDER BY Name")

# ------------------------------------------------------------------ units (Data Loader upsert on Unit_Code__c)
RES = [("1BHK", 600, 900, 12000), ("2BHK", 950, 1300, 20000), ("3BHK", 1400, 1900, 32000), ("Studio", 380, 520, 9000),
       ("4BHK", 2100, 2800, 55000)]
COM = [("Shop", 250, 600, 35000), ("Office", 800, 3000, 90000)]
CITY_X = {"Chennai": 1.1, "Bengaluru": 1.25, "Hyderabad": 1.05, "Coimbatore": 0.8, "Mysuru": 0.75, "Warangal": 0.6}
units = []
for pi, p in enumerate(prop_rows):
    kinds = RES if p["Property_Type__c"] == "Residential" else COM if p["Property_Type__c"] == "Commercial" \
        else RES[:2] + COM
    for u in range(8):
        floor = u // 2 + 1
        typ, lo, hi, base = kinds[(u + pi) % len(kinds)]
        rent = round(base * CITY_X[p["City__c"]] * rnd.uniform(0.9, 1.15), -2)
        units.append({"Unit_Code__c": f"P{pi + 1:02d}-{floor}{(u % 2) + 1:02d}", "Property__c": p["Id"],
                      "Unit_Type__c": typ, "Floor__c": floor, "Area_Sq_Ft__c": rnd.randint(lo, hi),
                      "Monthly_Rent__c": rent,
                      "Furnishing__c": rnd.choice(["Unfurnished", "Semi-furnished", "Fully furnished"]),
                      "Status__c": rnd.choices(["Occupied", "Vacant", "Reserved", "Under Repair"], [65, 25, 5, 5])[0]})
print("Units (upsert on Unit_Code__c)")
load("Unit__c", write("units.csv", units), upsert_key="Unit_Code__c")

# ------------------------------------------------------------------ unit amenities (junction)
if not query("SELECT Id FROM Unit_Amenity__c LIMIT 1"):
    unit_ids = [r["Id"] for r in query("SELECT Id FROM Unit__c")]
    amen_ids = [r["Id"] for r in query("SELECT Id FROM Amenity__c")]
    ua = []
    for uid in rnd.sample(unit_ids, 60):
        for aid in rnd.sample(amen_ids, 3):
            ua.append({"Unit__c": uid, "Amenity__c": aid})
    print("Unit amenities")
    load("Unit_Amenity__c", write("unit_amenities.csv", ua))

print("\nCounts:")
for o in ["Account", "Contact", "Amenity__c", "Property__c", "Unit__c", "Unit_Amenity__c"]:
    print(f"  {o:<16}", sf("data", "query", "--query", f"SELECT COUNT() FROM {o}")["totalSize"])
