/** All lease and invoice queries in one place. Every filter uses a bind variable. */
public with sharing class LeaseSelector {
    /** Relationship query: lease with its unit's property and the tenant's email. */
    public static List<Lease__c> byStatus(String status) {
        return [
            SELECT Id, Name, Unit__c, Unit__r.Name, Unit__r.Property__r.Name, Tenant__c, Tenant__r.Email,
                   Monthly_Rent__c, Start_Date__c, End_Date__c
            FROM Lease__c
            WHERE Status__c = :status
        ];
    }

    /** Child subquery: leases with their unpaid invoices. */
    public static List<Lease__c> withOpenInvoices(Set<Id> leaseIds) {
        return [
            SELECT Id, Name, (SELECT Id, Invoice_Month__c, Balance__c FROM Rent_Invoices__r WHERE Paid__c = false)
            FROM Lease__c
            WHERE Id IN :leaseIds
        ];
    }

    /** Aggregate: unpaid balance per lease on invoices due before the cutoff. */
    public static Map<Id, Decimal> overdueBalanceByLease(Set<Id> leaseIds, Date dueBefore) {
        Map<Id, Decimal> result = new Map<Id, Decimal>();
        for (AggregateResult ar : [
            SELECT Lease__c leaseId, SUM(Balance__c) balance
            FROM Rent_Invoice__c
            WHERE Lease__c IN :leaseIds AND Paid__c = false AND Due_Date__c < :dueBefore
            GROUP BY Lease__c
        ]) {
            result.put((Id) ar.get('leaseId'), (Decimal) ar.get('balance'));
        }
        return result;
    }
}
