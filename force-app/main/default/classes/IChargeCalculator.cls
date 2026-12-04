/**
 * One rule that adds an amount to a monthly rent invoice.
 * RentInvoiceService works with a List<IChargeCalculator>, so new charges can be added
 * without changing the service (polymorphism).
 */
public interface IChargeCalculator {
    /** Load whatever the rule needs for all leases at once (one query per rule, never per lease). */
    void prepare(List<Lease__c> leases, Date invoiceMonth);

    /** Amount for one lease and month. */
    Decimal calculate(Lease__c lease, Date invoiceMonth);

    /** Rent_Invoice__c field the amount is added to. */
    String targetField();
}
