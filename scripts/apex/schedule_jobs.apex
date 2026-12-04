// Epic E.5: schedule the monthly invoice batch and the daily escalation check, then run this month's invoices once.
Set<String> existing = new Set<String>();
for (CronTrigger ct : [SELECT CronJobDetail.Name FROM CronTrigger]) existing.add(ct.CronJobDetail.Name);
if (!existing.contains('Nestora Monthly Rent Invoices')) RentInvoiceScheduler.scheduleMonthly();
if (!existing.contains('Nestora Maintenance Escalation')) System.schedule('Nestora Maintenance Escalation', '0 0 6 * * ?', new MaintenanceEscalationService());
Id jobId = Database.executeBatch(new RentInvoiceBatch(Date.today()), 200);
System.debug('NESTORA batch ' + jobId);
