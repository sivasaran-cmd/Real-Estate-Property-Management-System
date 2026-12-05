// Epic H sample history: two earlier months of invoices with realistic payments, some overdue and closed requests.
// Safe to run again (invoices upsert on Invoice_Key__c).
Date dec = Date.today().toStartOfMonth();
Date oct = dec.addMonths(-2);
Date nov = dec.addMonths(-1);
List<Lease__c> leases = [SELECT Id, Name, Unit__c, Tenant__c, Monthly_Rent__c, Start_Date__c FROM Lease__c WHERE Status__c IN ('Active', 'Renewal Due') ORDER BY Name];
RentInvoiceService svc = new RentInvoiceService();

Map<Date, Integer> paidShare = new Map<Date, Integer>{ oct => 92, nov => 85, dec => 35 };
for (Date m : new List<Date>{ oct, nov, dec }) {
    List<Lease__c> active = new List<Lease__c>();
    for (Lease__c l : leases) if (l.Start_Date__c <= m.addMonths(1).addDays(-1)) active.add(l);
    List<Rent_Invoice__c> invs = svc.generate(active, m);
    List<Rent_Invoice__c> paid = new List<Rent_Invoice__c>();
    Integer i = 0;
    for (Rent_Invoice__c inv : [SELECT Id, Amount__c, Late_Fee__c, Paid__c FROM Rent_Invoice__c WHERE Invoice_Month__c = :m ORDER BY Invoice_Key__c]) {
        i++;
        if (!inv.Paid__c && Math.mod(i * 37, 100) < paidShare.get(m)) {
            paid.add(new Rent_Invoice__c(Id = inv.Id, Amount_Paid__c = inv.Amount__c + inv.Late_Fee__c, Payment_Date__c = m.addDays(Math.mod(i, 9) + 1)));
        }
    }
    update paid;
    System.debug('NESTORA ' + m + ': ' + invs.size() + ' invoices, ' + paid.size() + ' newly paid');
}

// maintenance: 40 overdue, 30 closed with costs
List<Maintenance_Request__c> mrs = [SELECT Id, Category__c FROM Maintenance_Request__c WHERE Status__c NOT IN ('Closed', 'Rejected') ORDER BY Name LIMIT 70];
List<Maintenance_Request__c> upd = new List<Maintenance_Request__c>();
for (Integer i = 0; i < mrs.size(); i++) {
    Maintenance_Request__c m = new Maintenance_Request__c(Id = mrs[i].Id);
    if (i < 40) {
        m.Due_Date__c = Date.today().addDays(-(2 + Math.mod(i * 7, 15)));
    } else {
        m.Status__c = 'Closed';
        m.Actual_Cost__c = 800 + Math.mod(i * 613, 9000);
        m.Closed_Date__c = Date.today().addDays(-Math.mod(i * 5, 40));
    }
    upd.add(m);
}
update upd;
System.debug('NESTORA maintenance updated: ' + upd.size());
