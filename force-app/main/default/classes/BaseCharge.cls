/**
 * Shared behaviour for every charge: rounding, proration and the late fee settings.
 */
public abstract class BaseCharge implements IChargeCalculator {
    protected Late_Fee_Setting__mdt settings;

    public BaseCharge() {
        settings = loadSettings();
    }

    public static Late_Fee_Setting__mdt loadSettings() {
        Late_Fee_Setting__mdt s = Late_Fee_Setting__mdt.getInstance('Default');
        if (s == null) {
            s = new Late_Fee_Setting__mdt(Grace_Days__c = 5, Fee_Percent__c = 2, Recoverable_Categories__c = '');
        }
        return s;
    }

    public virtual void prepare(List<Lease__c> leases, Date invoiceMonth) {
    }

    public abstract Decimal calculate(Lease__c lease, Date invoiceMonth);

    public virtual String targetField() {
        return 'Amount__c';
    }

    /** Rounds to whole rupees. */
    public static Decimal roundRupees(Decimal amount) {
        return amount == null ? 0 : amount.setScale(0, System.RoundingMode.HALF_UP);
    }

    /** Rent for the part of the month from startDate to month end. */
    public static Decimal prorate(Decimal monthlyRent, Date startDate) {
        if (monthlyRent == null || startDate == null) {
            return 0;
        }
        Integer daysInMonth = Date.daysInMonth(startDate.year(), startDate.month());
        Integer daysUsed = daysInMonth - startDate.day() + 1;
        return roundRupees(monthlyRent * daysUsed / daysInMonth);
    }
}
