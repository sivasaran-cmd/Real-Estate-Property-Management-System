/** Lease: default deposit; when a lease ends early, cancel its unpaid invoices for later months. */
public with sharing class LeaseTriggerHandler extends TriggerHandler {
    @TestVisible
    private static Set<Id> processed = new Set<Id>();

    protected override Boolean isEnabled() { return settingOn('Lease_Trigger_Enabled__c'); }

    protected override void beforeInsert(List<SObject> newList) {
        for (Lease__c l : (List<Lease__c>) newList) {
            if (l.Security_Deposit__c == null && l.Monthly_Rent__c != null) {
                l.Security_Deposit__c = l.Monthly_Rent__c * 2;
            }
        }
    }

    protected override void afterUpdate(List<SObject> newList, Map<Id, SObject> oldMap) {
        Map<Id, Date> endedOn = new Map<Id, Date>();
        for (Lease__c l : (List<Lease__c>) newList) {
            Lease__c old = (Lease__c) oldMap.get(l.Id);
            Boolean finished = (l.Status__c == 'Terminated' || l.Status__c == 'Ended') && l.Status__c != old.Status__c;
            if (finished && !processed.contains(l.Id)) {
                processed.add(l.Id);
                endedOn.put(l.Id, Date.today());
            }
        }
        if (endedOn.isEmpty()) {
            return;
        }
        Date nextMonth = Date.today().toStartOfMonth().addMonths(1);
        delete [
            SELECT Id FROM Rent_Invoice__c
            WHERE Lease__c IN :endedOn.keySet() AND Paid__c = false AND Invoice_Month__c >= :nextMonth
        ];
    }
}
