/** Creates this month's invoices for every Active or Renewal Due lease, 200 leases per execute. */
public with sharing class RentInvoiceBatch implements Database.Batchable<SObject>, Database.Stateful {
    private Date invoiceMonth;
    public Integer invoicesCreated = 0;

    public RentInvoiceBatch(Date invoiceMonth) {
        this.invoiceMonth = invoiceMonth.toStartOfMonth();
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        Date monthEnd = invoiceMonth.addMonths(1).addDays(-1);
        return Database.getQueryLocator([
            SELECT Id, Name, Unit__c, Tenant__c, Monthly_Rent__c, Start_Date__c, End_Date__c
            FROM Lease__c
            WHERE Status__c IN ('Active', 'Renewal Due') AND Start_Date__c <= :monthEnd AND End_Date__c >= :invoiceMonth
        ]);
    }

    public void execute(Database.BatchableContext bc, List<Lease__c> scope) {
        invoicesCreated += new RentInvoiceService().generate(scope, invoiceMonth).size();
    }

    public void finish(Database.BatchableContext bc) {
        System.debug(LoggingLevel.INFO, 'RentInvoiceBatch finished: ' + invoicesCreated + ' invoices for ' + invoiceMonth);
    }
}
