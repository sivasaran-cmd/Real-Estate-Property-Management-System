# Nestora Property Hub – Real Estate Property Management System

A Salesforce CRM for a rental property company that manages residential and commercial units in Chennai, Coimbatore, Bengaluru, Mysuru, Hyderabad and Warangal. It replaces spreadsheets and phone calls with one app for properties, units, leases, monthly rent invoices and maintenance requests.

Built as an SFDX project on a free Developer Edition org (API 62.0, source API 67.0).

## What it does

| Who | What they use it for |
| --- | --- |
| Leasing Agent | Find a vacant unit (Leasing Console), reserve it and create a lease with the New Lease flow |
| Maintenance Coordinator | Requests get a due date and a vendor automatically; overdue ones are escalated |
| Property Manager | Approves costs and concessions, sees only their city's records |
| Regional Manager / Director | Approve high-value requests, see every city on the Executive Dashboard |
| Finance Auditor | Read-only access to everything, no bank details |

## What is in the repo

| Area | Main components |
| --- | --- |
| Data model (Epic A) | `Property__c`, `Unit__c` (master-detail), `Lease__c`, `Rent_Invoice__c` (master-detail), `Maintenance_Request__c`, `Amenity__c`, `Unit_Amenity__c` (junction), Account record types Owner and Vendor; roll-ups and formulas such as Occupancy % |
| Configuration and data (Epic B) | Lightning app **Nestora Property Hub**, Dynamic Forms record pages, Paths, utility bar, queues, Tenant duplicate rule, sample data loaders |
| Security (Epic C) | Profiles Nestora Manager / Nestora Staff, role hierarchy, permission sets and the Regional Manager permission set group, field-level security, sharing rules, restriction rule on Lease |
| Declarative automation (Epic D) | 4 validation rules (with a Bypass_Validation custom permission), 7 flows including the scheduled **Lease Renewal Reminder** and the **New Lease** screen flow, 2 multi-step approval processes |
| Apex (Epic E) | `IChargeCalculator` → `BaseCharge` → Rent / Late Fee / Maintenance Recovery charges, `RentInvoiceService`, `RentInvoiceBatch` + monthly scheduler, `PaymentStatusQueueable` (Named Credential callout), `Maintenance_Escalation__e` platform event, one trigger per object with a `TriggerHandler` base class, `Late_Fee_Setting__mdt` and `Trigger_Settings__c` |
| Tests (Epic F) | `TestDataFactory` + 7 test classes: 27 tests, 98% coverage, every class above 90% |
| LWC (Epic G) | `unitSearch` on the **Leasing Console** tab and the Property page, backed by `UnitSearchController` |
| Reports (Epic H) | 4 custom report types, 8 reports, **Nestora Executive Dashboard** (dynamic, City filter) |

## Deploy to a new Developer Edition org

1. Log in and set the org as default:

   ```bash
   sf org login web --alias nestora --set-default
   ```

2. Deploy everything (Developer Edition orgs do not need tests to deploy):

   ```bash
   sf project deploy start --source-dir force-app --test-level NoTestRun
   ```

   If the matching rule is still activating, run the same command again a minute later for the duplicate rule.

3. Give yourself the admin permission set:

   ```bash
   sf org assign permset --name Nestora_Admin
   ```

4. Load sample data (properties, units, tenants, leases, maintenance requests):

   ```bash
   python3 scripts/data/load_data.py nestora
   python3 scripts/data/load_epic_d.py nestora
   ```

5. Create the test users, schedule the jobs and add invoice history:

   ```bash
   sf apex run --file scripts/apex/create_test_users.apex
   sf apex run --file scripts/apex/schedule_jobs.apex
   sf apex run --file scripts/apex/sample_history.apex
   ```

6. Run the tests:

   ```bash
   sf apex run test --test-level RunLocalTests --code-coverage --wait 30
   ```

7. Open the app and pick **Nestora Property Hub** in the App Launcher:

   ```bash
   sf org open
   ```

## Notes

- The Named Credential `Payment_Mock` points to a placeholder address; tests use `HttpCalloutMock`. Point it at a real or mock gateway to try live payment checks.
- Scheduled Apex classes cannot be redeployed while their jobs are scheduled. Abort the job in Setup → Scheduled Jobs, deploy, then run `scripts/apex/schedule_jobs.apex` again.
- After deploying a change to the LWC, hard-refresh the browser (Cmd+Shift+R) so Lightning does not serve the cached component.

## Project documents

- Solution design and submission document: shared Google Doc (link in the submission form).
- Demo video script: [docs/DEMO_SCRIPT.md](docs/DEMO_SCRIPT.md).
