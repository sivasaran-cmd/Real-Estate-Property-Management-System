trigger LeaseTrigger on Lease__c (before insert, before update, after insert, after update) {
    new LeaseTriggerHandler().run();
}
