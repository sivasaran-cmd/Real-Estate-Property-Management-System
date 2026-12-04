/** Bills the tenant for closed repairs in tenant-damage categories (from Late_Fee_Setting__mdt). */
public class MaintenanceRecoveryCharge extends BaseCharge {
    private Map<String, Decimal> costByUnitTenant = new Map<String, Decimal>();

    public override void prepare(List<Lease__c> leases, Date invoiceMonth) {
        Set<String> categories = new Set<String>();
        for (String c : String.valueOf(settings.Recoverable_Categories__c == null ? '' : settings.Recoverable_Categories__c).split(';')) {
            if (String.isNotBlank(c)) {
                categories.add(c.trim());
            }
        }
        if (categories.isEmpty()) {
            return;
        }
        Set<Id> unitIds = new Set<Id>();
        for (Lease__c l : leases) {
            unitIds.add(l.Unit__c);
        }
        Date fromDate = invoiceMonth.addMonths(-1);
        for (Maintenance_Request__c mr : [
            SELECT Unit__c, Tenant__c, Actual_Cost__c
            FROM Maintenance_Request__c
            WHERE Unit__c IN :unitIds AND Status__c = 'Closed' AND Category__c IN :categories
              AND Closed_Date__c >= :fromDate AND Closed_Date__c < :invoiceMonth AND Actual_Cost__c != null
        ]) {
            String key = mr.Unit__c + '|' + mr.Tenant__c;
            Decimal soFar = costByUnitTenant.containsKey(key) ? costByUnitTenant.get(key) : 0;
            costByUnitTenant.put(key, soFar + mr.Actual_Cost__c);
        }
    }

    public override Decimal calculate(Lease__c lease, Date invoiceMonth) {
        Decimal cost = costByUnitTenant.get(lease.Unit__c + '|' + lease.Tenant__c);
        return roundRupees(cost);
    }
}
