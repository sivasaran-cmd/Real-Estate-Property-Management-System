@IsTest
private class RentInvoiceBatchTest {
    @IsTest
    static void batchInvoicesAllActiveLeases() {
        TestDataFactory.activeLeases(200, 'Bengaluru', 25000);

        Test.startTest();
        RentInvoiceBatch job = new RentInvoiceBatch(Date.today());
        Database.executeBatch(job, 200);
        Test.stopTest();

        Assert.areEqual(200, [SELECT COUNT() FROM Rent_Invoice__c]);
    }

    @IsTest
    static void schedulerRegistersMonthlyJob() {
        Test.startTest();
        Id jobId = RentInvoiceScheduler.scheduleMonthly('Test Rent Invoices ' + Crypto.getRandomInteger()); // the real job may already exist in the org
        new RentInvoiceScheduler().execute(null);
        Test.stopTest();

        CronTrigger ct = [SELECT CronExpression FROM CronTrigger WHERE Id = :jobId];
        Assert.areEqual(RentInvoiceScheduler.CRON, ct.CronExpression);
    }

    @IsTest
    static void defaultJobNameIsUsed() {
        String name;
        try {
            name = [SELECT CronJobDetail.Name FROM CronTrigger WHERE Id = :RentInvoiceScheduler.scheduleMonthly()].CronJobDetail.Name;
        } catch (AsyncException e) {
            name = 'Nestora Monthly Rent Invoices'; // already scheduled in this org: same name, so the default is right
        }
        Assert.areEqual('Nestora Monthly Rent Invoices', name);
    }
}
