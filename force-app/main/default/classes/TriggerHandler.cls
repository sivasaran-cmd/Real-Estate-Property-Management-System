/**
 * Base class for trigger handlers: one trigger per object calls new XHandler().run().
 * Each handler can be switched off in Trigger_Settings__c.
 */
public virtual class TriggerHandler {
    @TestVisible
    private static Set<String> bypassed = new Set<String>();

    public void run() {
        if (!Trigger.isExecuting || bypassed.contains(handlerName()) || !isEnabled()) {
            return;
        }
        switch on Trigger.operationType {
            when BEFORE_INSERT { beforeInsert(Trigger.new); }
            when BEFORE_UPDATE { beforeUpdate(Trigger.new, Trigger.oldMap); }
            when AFTER_INSERT { afterInsert(Trigger.new); }
            when AFTER_UPDATE { afterUpdate(Trigger.new, Trigger.oldMap); }
            when else { }
        }
    }

    public static void bypass(String name) { bypassed.add(name); }
    public static void clearBypass(String name) { bypassed.remove(name); }

    protected virtual Boolean isEnabled() { return true; }
    protected virtual String handlerName() { return String.valueOf(this).substringBefore(':'); }

    protected virtual void beforeInsert(List<SObject> newList) {}
    protected virtual void beforeUpdate(List<SObject> newList, Map<Id, SObject> oldMap) {}
    protected virtual void afterInsert(List<SObject> newList) {}
    protected virtual void afterUpdate(List<SObject> newList, Map<Id, SObject> oldMap) {}

    protected Boolean settingOn(String field) {
        Trigger_Settings__c s = Trigger_Settings__c.getInstance();
        Object v = s == null ? null : s.get(field);
        return v == null || (Boolean) v;
    }
}
