# Nestora Property Hub – Real Estate Property Management System

A Salesforce CRM for **Nestora Property Services**, a rental company with 45 buildings and 360 homes, shops and offices across Chennai, Coimbatore, Bengaluru, Mysuru, Hyderabad and Warangal. It replaces Excel sheets and WhatsApp groups with one app for properties, units, leases, monthly rent invoices and maintenance requests.

Built as a Salesforce DX project on a free Developer Edition org (API 62.0).

**Live demo (no login needed):** https://gmailcom05-dev-ed.develop.my.salesforce-sites.com/nestora – a read-only public page served by Salesforce Sites that shows live figures from the org: occupancy by city, vacant units and open maintenance requests. The full app (Leasing Console, flows, approvals, dashboards) is only for signed-in staff.

![Nestora home page with the executive dashboard](docs/images/home.png)

## Who uses it

| Role | What they do in the app |
| --- | --- |
| Leasing Agent | Finds a vacant unit in the **Leasing Console**, reserves it and creates the lease with the **New Lease** flow |
| Maintenance Coordinator | Logs repairs; each request gets a due date and a vendor automatically, and overdue ones are escalated |
| Property Manager | Approves costs and concessions and sees only their own city's buildings |
| Regional Manager / Director | Approve high-value requests and watch every city on the **Executive Dashboard** |
| Finance Auditor | Read-only access to everything, without owners' bank details |

## Features by epic

| Epic | What is built |
| --- | --- |
| A – Data model | `Property__c`, `Unit__c` (master-detail), `Lease__c`, `Rent_Invoice__c` (master-detail), `Maintenance_Request__c`, `Amenity__c`, `Unit_Amenity__c` (junction); Account record types Owner, Vendor and Tenant Group; roll-ups and formulas such as Occupancy % |
| B – Configuration and data | Lightning app with a **Nestora Home** page, full page layouts, **Dynamic Forms** record pages, **Paths** with guidance, utility bar, "All" list views, queues, Tenant duplicate and matching rules, sample-data loaders |
| C – Security | Private sharing, role hierarchy, profiles **Nestora Manager** / **Nestora Staff**, permission sets and the **Regional Manager** permission set group, field-level security, city sharing rules, account sharing rule for staff, restriction rule on Lease |
| D – Declarative automation | 4 validation rules with a `Bypass_Validation` custom permission, record-triggered flows (due date, vendor assignment with fault and scheduled paths, lease → unit status), daily **Lease Renewal Reminder**, **New Lease** screen flow, 2 three-step approval processes |
| E – Apex | `IChargeCalculator` → `BaseCharge` → Rent / Late Fee / Maintenance Recovery charges, `RentInvoiceService`, monthly `RentInvoiceBatch` + scheduler, `PaymentStatusQueueable` (Named Credential callout), `Maintenance_Escalation__e` platform event, one trigger per object with a `TriggerHandler` base class, `Late_Fee_Setting__mdt` and `Trigger_Settings__c` |
| F – Testing | `TestDataFactory` + 7 test classes: **27 tests, 98% coverage**, every class above 90% |
| G – LWC | `unitSearch` on the **Leasing Console** tab, the Home page and the Property page, backed by `UnitSearchController` (with sharing, user-mode queries) |
| H – Reports | 4 custom report types, 8 reports (bucket field, cross filter, summary formulas) and the dynamic **Nestora Executive Dashboard** with a City filter |
| I – Documentation | This README, [demo video script](docs/DEMO_SCRIPT.md), solution document (shared separately) |

## Screenshots

| | |
| --- | --- |
| ![Leasing Console](docs/images/leasing-console.png) **Leasing Console** – vacant-unit search (LWC) | ![New Lease flow](docs/images/new-lease-prorated.png) **New Lease flow** – prorated first-month rent from Apex |
| ![Property](docs/images/property.png) **Property** – roll-ups and occupancy | ![Lease](docs/images/lease-path.png) **Lease** – Path, Dynamic Forms and rent invoices |
| ![Dashboard](docs/images/dashboard.png) **Executive Dashboard** – occupancy, open requests, rent collected | ![Dashboard](docs/images/dashboard-arrears.png) **Arrears by city** and top 10 overdue requests |
| ![Vendor flow](docs/images/vendor-flow.png) **Vendor assignment flow** – fault path and scheduled path | ![Approval](docs/images/approval-process.png) **Maintenance Cost Approval** – three steps |
| ![Security](docs/images/security-chennai-manager.png) **Security** – the Chennai property manager sees only 11 buildings | ![Class diagram](docs/images/apex-class-diagram.png) **Apex class diagram** |

## Deploy to a new Developer Edition org

1. Log in and set the org as the default:

   ```bash
   sf org login web --alias nestora --set-default
   ```

2. Deploy everything (Developer Edition orgs do not need tests to deploy):

   ```bash
   sf project deploy start --source-dir force-app --test-level NoTestRun
   ```

   If the duplicate rule fails because its matching rule is still activating, run the same command again a minute later.

3. Give yourself the admin permission set:

   ```bash
   sf org assign permset --name Nestora_Admin
   ```

4. Load the sample data (owners, vendors, properties, units, tenants, leases, maintenance requests):

   ```bash
   python3 scripts/data/load_data.py nestora
   python3 scripts/data/load_epic_d.py nestora
   ```

5. Create the test users, share tenants with staff, schedule the jobs and add invoice history:

   ```bash
   sf apex run --file scripts/apex/create_test_users.apex
   sf apex run --file scripts/apex/tenant_account.apex
   sf apex run --file scripts/apex/schedule_jobs.apex
   sf apex run --file scripts/apex/sample_history.apex
   ```

6. Run the tests:

   ```bash
   sf apex run test --test-level RunLocalTests --code-coverage --wait 30
   ```

7. Open the org and pick **Nestora Property Hub** in the App Launcher:

   ```bash
   sf org open
   ```

## Test users

`create_test_users.apex` creates three users without sending welcome emails:

| User | Profile | Role | Permission set |
| --- | --- | --- | --- |
| Test User A | Nestora Manager | Property Manager – Chennai | Property_Manager |
| Test User B | Nestora Staff | Leasing Agent – Chennai | Leasing_Agent |
| Test User C | Nestora Staff | Maintenance Coordinator – Chennai | Maintenance_Coordinator |

To log in as them, turn on Setup → Login Access Policies → "Administrators Can Log in as Any User", then use the **Login** link in Setup → Users.

## Project structure

```
force-app/main/default/
  objects/          custom objects, fields, validation rules, record types, list views
  classes/          Apex services, handlers, batch/queueable/schedulable jobs and tests
  triggers/         one trigger per object
  flows/            record-triggered, scheduled and screen flows
  lwc/unitSearch/   Leasing Console component
  pages/            NestoraShowcase – the public live demo page (Salesforce Sites)
  flexipages/       Home, record and app pages, utility bar
  approvalProcesses/, workflows/   approval processes and their field updates
  permissionsets/, permissionsetgroups/, profiles/, roles/, sharingRules/, restrictionRules/
  reportTypes/, reports/, dashboards/
scripts/
  data/             sample-data loaders (Bulk API)
  apex/             test users, tenant sharing, job scheduling, invoice history
docs/
  DEMO_SCRIPT.md    demo video script
  images/           screenshots used in this README
```

## Notes

- The Named Credential `Payment_Mock` points to a placeholder address; the tests use `HttpCalloutMock`. Point it at a real or mock gateway to try live payment checks.
- A scheduled Apex class cannot be redeployed while its job is scheduled. Delete the job in Setup → Scheduled Jobs, deploy, then run `scripts/apex/schedule_jobs.apex` again.
- After deploying a change to the LWC, hard-refresh the browser (Cmd+Shift+R) so Lightning does not serve the cached component.
- Developer Edition data storage is 5 MB, so the sample data is a 360-unit slice of the full portfolio.
