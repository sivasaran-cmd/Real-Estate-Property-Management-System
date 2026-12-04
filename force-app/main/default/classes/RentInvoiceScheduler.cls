/** Runs RentInvoiceBatch on the 1st of every month at 1:00. Schedule with RentInvoiceScheduler.scheduleMonthly(). */
public with sharing class RentInvoiceScheduler implements Schedulable {
    public static final String CRON = '0 0 1 1 * ?';

    public void execute(SchedulableContext sc) {
        Database.executeBatch(new RentInvoiceBatch(Date.today()), 200);
    }

    public static Id scheduleMonthly() {
        return System.schedule('Nestora Monthly Rent Invoices', CRON, new RentInvoiceScheduler());
    }
}
