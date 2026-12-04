/** Publishes Maintenance_Escalation__e for open requests 3 or more days past due. Runs daily via the Schedulable. */
public with sharing class MaintenanceEscalationService implements Schedulable {
    public static final Integer DAYS_OVERDUE = 3;

    public void execute(SchedulableContext sc) {
        publishOverdue();
    }

    public static Integer publishOverdue() {
        Date cutoff = Date.today().addDays(-DAYS_OVERDUE);
        List<Maintenance_Escalation__e> events = new List<Maintenance_Escalation__e>();
        for (Maintenance_Request__c mr : [
            SELECT Id, Due_Date__c, Unit__r.Name
            FROM Maintenance_Request__c
            WHERE Status__c NOT IN ('Closed', 'Rejected') AND Due_Date__c <= :cutoff
            LIMIT 2000
        ]) {
            events.add(new Maintenance_Escalation__e(
                Request_Id__c = mr.Id,
                Days_Overdue__c = mr.Due_Date__c.daysBetween(Date.today()),
                Unit_Name__c = mr.Unit__r.Name
            ));
        }
        if (!events.isEmpty()) {
            EventBus.publish(events);
        }
        return events.size();
    }
}
