@IsTest
private class RentInvoiceServiceTest {
    @IsTest
    static void bulkCreatesOneInvoicePerLease() {
        List<Lease__c> leases = TestDataFactory.activeLeases(200, 'Chennai', 20000);
        Date month = Date.today().toStartOfMonth();

        Test.startTest();
        new RentInvoiceService().generate(leases, month);
        new RentInvoiceService().generate(leases, month); // second run must not duplicate
        Test.stopTest();

        Assert.areEqual(200, [SELECT COUNT() FROM Rent_Invoice__c]);
        Rent_Invoice__c inv = [SELECT Amount__c, Late_Fee__c, Due_Date__c, Invoice_Key__c FROM Rent_Invoice__c LIMIT 1];
        Assert.areEqual(20000, inv.Amount__c);
        Assert.areEqual(0, inv.Late_Fee__c);
        Assert.areEqual(month.addDays(5), inv.Due_Date__c, 'Due date = 1st + grace days from Late_Fee_Setting__mdt');
    }

    @IsTest
    static void prorationInStartMonth() {
        Date start = Date.today().toStartOfMonth().addMonths(1).addDays(15); // the 16th of next month
        List<Lease__c> leases = TestDataFactory.buildLeases(TestDataFactory.units(TestDataFactory.property('Chennai').Id, 1, 31000), 'Draft', start);
        insert leases;
        Lease__c l = [SELECT Id, Name, Unit__c, Tenant__c, Monthly_Rent__c, Start_Date__c FROM Lease__c LIMIT 1];

        Rent_Invoice__c inv = new RentInvoiceService().generate(new List<Lease__c>{ l }, start.toStartOfMonth())[0];

        Integer days = Date.daysInMonth(start.year(), start.month());
        Assert.areEqual((31000 * (days - 15) / (Decimal) days).setScale(0, System.RoundingMode.HALF_UP), inv.Amount__c);
    }

    @IsTest
    static void lateFeeOnOverdueBalance() {
        List<Lease__c> leases = TestDataFactory.activeLeases(1, 'Chennai', 10000);
        Date month = Date.today().toStartOfMonth();
        insert new Rent_Invoice__c(Lease__c = leases[0].Id, Invoice_Month__c = month.addMonths(-1),
            Due_Date__c = month.addMonths(-1).addDays(5), Amount__c = 10000, Late_Fee__c = 0, Amount_Paid__c = 0);

        Rent_Invoice__c inv = new RentInvoiceService().generate(leases, month)[0];

        Assert.areEqual(200, inv.Late_Fee__c, '2% of the 10,000 overdue balance');
    }

    @IsTest
    static void maintenanceRecoveryForTenantDamage() {
        List<Lease__c> leases = TestDataFactory.activeLeases(1, 'Chennai', 10000);
        Date month = Date.today().toStartOfMonth();
        insert new Maintenance_Request__c(Unit__c = leases[0].Unit__c, Tenant__c = leases[0].Tenant__c,
            Category__c = 'Appliance', Priority__c = 'Low', Status__c = 'Closed', Actual_Cost__c = 1500,
            Closed_Date__c = month.addDays(-3));

        Rent_Invoice__c inv = new RentInvoiceService().generate(leases, month)[0];

        Assert.areEqual(11500, inv.Amount__c, 'Rent plus the appliance repair');
    }

    @IsTest
    static void selectorQueries() {
        List<Lease__c> leases = TestDataFactory.activeLeases(2, 'Chennai', 10000);
        new RentInvoiceService().generate(leases, Date.today().toStartOfMonth());

        Assert.areEqual(2, LeaseSelector.byStatus('Active').size());
        List<Lease__c> withOpen = LeaseSelector.withOpenInvoices(new Map<Id, Lease__c>(leases).keySet());
        Assert.areEqual(1, withOpen[0].Rent_Invoices__r.size());
        Assert.areEqual(2, LeaseSelector.overdueBalanceByLease(new Map<Id, Lease__c>(leases).keySet(), Date.today().addMonths(2)).size());
    }

    @IsTest
    static void validationBlocksBadLease() {
        List<Lease__c> leases = TestDataFactory.buildLeases(TestDataFactory.units(TestDataFactory.property('Chennai').Id, 1, 10000), 'Draft', Date.today());
        leases[0].End_Date__c = Date.today().addDays(-1);
        try {
            insert leases;
            Assert.fail('Expected the Lease_End_After_Start validation rule to block the insert');
        } catch (DmlException e) {
            Assert.isTrue(e.getMessage().contains('End date must be after the start date'), e.getMessage());
        }
    }
}
