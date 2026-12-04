/** Rent Invoice: mark paid when fully paid; when a payment reference is entered, check it with the gateway. */
public with sharing class RentInvoiceTriggerHandler extends TriggerHandler {
    protected override Boolean isEnabled() { return settingOn('Rent_Invoice_Trigger_Enabled__c'); }

    protected override void beforeInsert(List<SObject> newList) { markPaid((List<Rent_Invoice__c>) newList); }

    protected override void beforeUpdate(List<SObject> newList, Map<Id, SObject> oldMap) { markPaid((List<Rent_Invoice__c>) newList); }

    protected override void afterUpdate(List<SObject> newList, Map<Id, SObject> oldMap) {
        Set<Id> toCheck = new Set<Id>();
        for (Rent_Invoice__c inv : (List<Rent_Invoice__c>) newList) {
            Rent_Invoice__c old = (Rent_Invoice__c) oldMap.get(inv.Id);
            if (!inv.Paid__c && String.isNotBlank(inv.Payment_Reference__c) && inv.Payment_Reference__c != old.Payment_Reference__c) {
                toCheck.add(inv.Id);
            }
        }
        if (!toCheck.isEmpty() && !System.isBatch() && !System.isFuture() && !System.isQueueable()
                && Limits.getQueueableJobs() < Limits.getLimitQueueableJobs()) {
            System.enqueueJob(new PaymentStatusQueueable(toCheck));
        }
    }

    private void markPaid(List<Rent_Invoice__c> invoices) {
        for (Rent_Invoice__c inv : invoices) {
            Decimal due = (inv.Amount__c == null ? 0 : inv.Amount__c) + (inv.Late_Fee__c == null ? 0 : inv.Late_Fee__c);
            if (!inv.Paid__c && inv.Amount_Paid__c != null && due > 0 && inv.Amount_Paid__c >= due) {
                inv.Paid__c = true;
                if (inv.Payment_Date__c == null) {
                    inv.Payment_Date__c = Date.today();
                }
            }
        }
    }
}
