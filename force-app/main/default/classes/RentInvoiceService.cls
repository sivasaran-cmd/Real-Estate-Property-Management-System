/**
 * Builds one Rent_Invoice__c per lease per month from a list of charge rules.
 * Safe to run twice for the same month: Invoice_Key__c is an external ID and the upsert updates.
 */
public with sharing class RentInvoiceService {
    private List<IChargeCalculator> charges;

    public RentInvoiceService() {
        this(new List<IChargeCalculator>{ new RentCharge(), new LateFeeCharge(), new MaintenanceRecoveryCharge() });
    }

    public RentInvoiceService(List<IChargeCalculator> charges) {
        this.charges = charges;
    }

    public static String invoiceKey(Lease__c lease, Date invoiceMonth) {
        return lease.Name + '-' + String.valueOf(invoiceMonth.year()) + '-' + String.valueOf(invoiceMonth.month()).leftPad(2, '0');
    }

    public List<Rent_Invoice__c> generate(List<Lease__c> leases, Date invoiceMonth) {
        invoiceMonth = invoiceMonth.toStartOfMonth();
        Integer graceDays = Integer.valueOf(BaseCharge.loadSettings().Grace_Days__c);
        for (IChargeCalculator charge : charges) {
            charge.prepare(leases, invoiceMonth);
        }
        List<Rent_Invoice__c> invoices = new List<Rent_Invoice__c>();
        for (Lease__c lease : leases) {
            Rent_Invoice__c inv = new Rent_Invoice__c(
                Lease__c = lease.Id,
                Invoice_Key__c = invoiceKey(lease, invoiceMonth),
                Invoice_Month__c = invoiceMonth,
                Due_Date__c = invoiceMonth.addDays(graceDays),
                Amount__c = 0,
                Late_Fee__c = 0
            );
            for (IChargeCalculator charge : charges) {
                String field = charge.targetField();
                Decimal current = (Decimal) inv.get(field);
                inv.put(field, (current == null ? 0 : current) + charge.calculate(lease, invoiceMonth));
            }
            invoices.add(inv);
        }
        upsert invoices Invoice_Key__c;
        return invoices;
    }
}
