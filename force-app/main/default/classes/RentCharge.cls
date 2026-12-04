/** Monthly rent; prorated in the month the lease starts. */
public class RentCharge extends BaseCharge {
    public override Decimal calculate(Lease__c lease, Date invoiceMonth) {
        if (lease.Start_Date__c != null && lease.Start_Date__c > invoiceMonth
                && lease.Start_Date__c.toStartOfMonth() == invoiceMonth) {
            return prorate(lease.Monthly_Rent__c, lease.Start_Date__c);
        }
        return roundRupees(lease.Monthly_Rent__c);
    }
}
