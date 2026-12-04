/** Fee_Percent__c of the unpaid balance on invoices more than Grace_Days__c past due. */
public class LateFeeCharge extends BaseCharge {
    private Map<Id, Decimal> overdueByLease = new Map<Id, Decimal>();

    public override void prepare(List<Lease__c> leases, Date invoiceMonth) {
        Date cutoff = invoiceMonth.addDays(-Integer.valueOf(settings.Grace_Days__c));
        overdueByLease = LeaseSelector.overdueBalanceByLease(new Map<Id, Lease__c>(leases).keySet(), cutoff);
    }

    public override Decimal calculate(Lease__c lease, Date invoiceMonth) {
        Decimal overdue = overdueByLease.get(lease.Id);
        if (overdue == null || overdue <= 0) {
            return 0;
        }
        return roundRupees(overdue * settings.Fee_Percent__c / 100);
    }

    public override String targetField() {
        return 'Late_Fee__c';
    }
}
