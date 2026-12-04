# Nestora Property Hub – Real Estate Property Management System

Salesforce capstone project (SFDX). Built for a free Developer Edition org.

## What is in the repo (Epic A – Data Model)

| Object | Type | Key relationships |
| --- | --- | --- |
| `Property__c` | Custom, OWD Private | Lookup → Account (Owner record type) |
| `Unit__c` | Custom, Controlled by Parent | **Master-detail → Property__c** |
| `Lease__c` | Custom, OWD Private, history on | Lookup → Unit__c, Lookup → Contact (Tenant) |
| `Rent_Invoice__c` | Custom, Controlled by Parent | **Master-detail → Lease__c** |
| `Maintenance_Request__c` | Custom, OWD Private, history on | Lookup → Unit__c, Contact (Tenant), Account (Vendor record type) |
| `Amenity__c` | Custom, Public Read Only | – |
| `Unit_Amenity__c` | **Junction** | Master-detail → Unit__c and → Amenity__c |
| Account | Standard | Record types `Owner`, `Vendor`; vendor and owner fields |
| Contact | Standard | Tenants and owner contacts |

Roll-ups and formulas:

- Property: `Total_Units__c`, `Occupied_Units__c` (Status = Occupied), `Potential_Monthly_Rent__c`, `Occupancy_Pct__c` (0% when no units).
- Lease: `Total_Arrears__c` and `Open_Invoices__c` (unpaid invoices), `Lease_Term_Months__c`, `Days_To_Expiry__c`, `Property_Name__c`.
- Rent Invoice: `Balance__c` = Amount + Late Fee − Amount Paid.
- Maintenance Request: `Days_Overdue__c`.
- Unit: `City__c` from the parent property; `Unit_Code__c` is the External ID used as the Data Loader upsert key.

Also included: Lightning app **Nestora Property Hub**, tabs for every custom object, and permission set **Nestora_Admin** (full access, for the System Administrator).

## Deploy to your Developer Edition org

1. Log in (opens a browser):

   ```bash
   sf org login web --alias nestora --set-default
   ```

2. Deploy the data model first:

   ```bash
   sf project deploy start --metadata CustomObject CustomField RecordType
   ```

3. Deploy the tabs on their own (a deploy is all-or-nothing, so this keeps a tab problem from blocking the rest):

   ```bash
   sf project deploy start --metadata CustomTab
   ```

   The tab icon (`<motif>`) names in `force-app/main/default/tabs/` are not yet confirmed. If this step fails with an invalid motif error, create the tabs in Setup → Tabs (pick any icon), then run `sf project retrieve start --metadata CustomTab` to pull the correct values into the repo.

4. Deploy the app and permission set:

   ```bash
   sf project deploy start --metadata CustomApplication PermissionSet
   ```

5. Give yourself access:

   ```bash
   sf org assign permset --name Nestora_Admin
   ```

6. Open the org and pick **Nestora Property Hub** in the App Launcher:

   ```bash
   sf org open
   ```

## Screenshots to take for Epic A (documentation)

- A-1 Object Manager list · A-2 app with tabs
- A-3/A-4 fields on Unit and Lease (External ID, picklists, help text)
- A-5/A-6 a master-detail field and the Owner lookup filter
- A-7/A-8 `Occupancy_Pct__c` formula editor and a Property record showing it
- A-9 Schema Builder with all 9 objects
