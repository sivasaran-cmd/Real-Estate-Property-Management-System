trigger MaintenanceRequestTrigger on Maintenance_Request__c (before insert, before update, after insert, after update) {
    new MaintenanceRequestTriggerHandler().run();
}
