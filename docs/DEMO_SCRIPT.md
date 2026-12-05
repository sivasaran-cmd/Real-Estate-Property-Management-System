# Demo Video Script – Nestora Property Hub (about 9 minutes)

The trainer asked for 5–10 minutes: about 70% showing the app as a client would use it, 30% technical. Record in one browser window at 100% zoom. Before recording: log in, open the **Nestora Property Hub** app, close other tabs, and hard-refresh (Cmd+Shift+R).

Have these ready in separate tabs so you do not search on camera:

- Leasing Console tab
- One Property record with vacant units (for example *Silver Oak Gardens RS Puram*, Coimbatore)
- One Maintenance Request with Estimated Cost over ₹25,000 (or set one during the demo)
- Nestora Executive Dashboard
- Setup → Apex Test Execution (or VS Code with the test results)

---

## Part 1 – Client-facing (about 6 min 15 s)

### 0:00 – 0:40 Introduction
**Say:** "Hi, I'm [name]. This is Nestora Property Hub, a Salesforce CRM for a rental company with 45 buildings and 360 units across six South Indian cities. Before this, leasing, rent and repairs were tracked in Excel and WhatsApp. I'll show how a leasing agent, a maintenance coordinator and a manager use it."

**Show:** the app home page and the navigation bar.

### 0:40 – 1:30 App tour and data model
**Show:** Properties tab → open a property. Point at Total Units, Occupied Units and Occupancy % (roll-ups). Open the Related tab: Units.
**Say:** "Each property owns its units (master-detail), so totals and occupancy update by themselves. Owners and vendors are Accounts with their own record types and page layouts."

### 1:30 – 3:00 Leasing a unit (LWC + screen flow)
**Show:** Leasing Console. Pick City = Chennai, Unit type = 2BHK, drag Maximum rent to about ₹30,000.
**Say:** "Agents filter vacant units live. The cards come from an Apex controller that respects sharing."
**Do:** click **Start Lease** on a card → point at the green toast and the unit disappearing from the list.
**Do:** in the New Lease flow: pick an existing tenant → Next → start date on the 16th of next month, end date a year later → tick **Offer concession**, show the Concession field appear, untick it → Next.
**Say:** "The flow checks the dates and calls Apex to work out the first month's prorated rent." Point at the rent shown on the last screen.

### 3:00 – 3:50 Lease record: Dynamic Forms and Path
**Show:** open the new Draft lease. Point at the Path (Draft → Pending Approval → Active…) and the guidance text.
**Do:** change Status to **Terminated** and show **Termination Reason** appearing (Dynamic Forms). Cancel.
**Do:** set Status to **Active**, save, open the unit → Status is now **Occupied** (record-triggered flow).

### 3:50 – 5:00 Maintenance and approvals
**Show:** Maintenance Requests → New: pick a Chennai unit, Category Plumbing, Priority High → Save.
**Say:** "A before-save flow sets the due date from priority, and an after-save flow assigns the best-rated plumber in that city and sends a bell notification." Point at Due Date (tomorrow), Vendor and Status = Assigned, and the bell icon.
**Do:** enter Estimated Cost ₹40,000 → **Submit for Approval** → show Approval History: Property Manager step, then Regional Manager because it is over ₹25,000.
**Do:** try closing a request without Actual Cost → show the validation error.

### 5:00 – 6:15 Reports and dashboard
**Show:** Nestora Executive Dashboard.
**Say:** "Management sees occupancy against the 80–90% target, arrears by city, rent collected by month, open requests and the ten most overdue jobs."
**Do:** set the City filter to Chennai, then back to All.
**Say:** "It is a dynamic dashboard: a Chennai manager sees only Chennai data."
**Show (quick):** the report *Arrears by City and Month* (matrix with Collection %) and *Units Without Maintenance Requests* (cross filter, Rent Band bucket).

---

## Part 2 – Technical (about 2 min 30 s)

### 6:15 – 7:05 Security
**Do:** Setup → Users → **Login** as Test User B (Leasing Agent – Chennai).
**Show:** Properties list shows only Chennai and Coimbatore. Open an Owner account: no bank account field. Log out.
**Say:** "Private sharing, a role hierarchy, city sharing rules, field-level security and a restriction rule that shows agents only Draft and Active leases."

### 7:05 – 8:05 Apex design
**Show:** VS Code: `IChargeCalculator`, `BaseCharge`, `RentInvoiceService.generate()`.
**Say:** "Each charge rule implements one interface, so the service just loops over them. It is bulk-safe and upserts on an invoice key, so the monthly batch can run twice without duplicates. The batch runs on the 1st at 1 AM, a queueable checks payments through a Named Credential, and a platform event fires for requests three days overdue."

### 8:05 – 8:40 Tests and debugging
**Show:** test run: 27 tests passed, 98% coverage.
**Say:** "One real bug: every new maintenance request failed to save. I logged the flow's fault message to an error object, found the notification step stored an unsupported output, and fixed it. A 200-record test now guards it."

### 8:40 – 9:00 Conclusion
**Say:** "Nestora Property Hub gives one place for leasing, rent and repairs, with automation, approvals and live dashboards. The code is on GitHub. Thank you."

---

## Checklist after recording

- [ ] Length 8–10 minutes
- [ ] Upload unlisted to YouTube or to the shared Google Drive folder
- [ ] Put the link and these timestamps in I.3 and Appendix D of the document and in SkillWallet
