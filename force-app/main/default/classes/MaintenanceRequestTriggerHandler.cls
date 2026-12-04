/** Maintenance Request: block assigning an inactive vendor. One query per trigger context. */
public with sharing class MaintenanceRequestTriggerHandler extends TriggerHandler {
    protected override Boolean isEnabled() { return settingOn('Maintenance_Trigger_Enabled__c'); }

    protected override void beforeInsert(List<SObject> newList) {
        checkVendors((List<Maintenance_Request__c>) newList, null);
    }

    protected override void beforeUpdate(List<SObject> newList, Map<Id, SObject> oldMap) {
        checkVendors((List<Maintenance_Request__c>) newList, oldMap);
    }

    private void checkVendors(List<Maintenance_Request__c> requests, Map<Id, SObject> oldMap) {
        Set<Id> vendorIds = new Set<Id>();
        for (Maintenance_Request__c mr : requests) {
            Boolean changed = oldMap == null || mr.Vendor__c != ((Maintenance_Request__c) oldMap.get(mr.Id)).Vendor__c;
            if (mr.Vendor__c != null && changed) {
                vendorIds.add(mr.Vendor__c);
            }
        }
        if (vendorIds.isEmpty()) {
            return;
        }
        Map<Id, Account> vendors = new Map<Id, Account>([SELECT Id, Active_Vendor__c FROM Account WHERE Id IN :vendorIds]);
        for (Maintenance_Request__c mr : requests) {
            Account v = vendors.get(mr.Vendor__c);
            if (v != null && !v.Active_Vendor__c) {
                mr.Vendor__c.addError('Vendor is inactive. Pick an active vendor.');
            }
        }
    }
}
