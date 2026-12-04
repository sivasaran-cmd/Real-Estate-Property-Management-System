trigger RentInvoiceTrigger on Rent_Invoice__c (before insert, before update, after insert, after update) {
    new RentInvoiceTriggerHandler().run();
}
