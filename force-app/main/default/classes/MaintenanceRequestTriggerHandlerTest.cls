@IsTest
private class MaintenanceRequestTriggerHandlerTest {
    @IsTest
    static void inactiveVendorIsBlocked() {
        List<Lease__c> leases = TestDataFactory.activeLeases(1, 'Chennai', 10000);
        Account inactive = TestDataFactory.vendor('Plumbing', 'Chennai', false);
        try {
            insert new Maintenance_Request__c(Unit__c = leases[0].Unit__c, Category__c = 'Plumbing', Priority__c = 'Low', Vendor__c = inactive.Id);
            Assert.fail('Inactive vendor should be rejected');
        } catch (DmlException e) {
            Assert.isTrue(e.getMessage().contains('Vendor is inactive'), e.getMessage());
        }
    }

    @IsTest
    static void bulkRequestsGetDueDateAndVendor() {
        List<Lease__c> leases = TestDataFactory.activeLeases(1, 'Chennai', 10000);
        Account v = TestDataFactory.vendor('Electrical', 'Chennai', true);
        List<Maintenance_Request__c> mrs = new List<Maintenance_Request__c>();
        for (Integer i = 0; i < 200; i++) {
            mrs.add(new Maintenance_Request__c(Unit__c = leases[0].Unit__c, Category__c = 'Electrical', Priority__c = 'Medium'));
        }
        Test.startTest();
        insert mrs;
        Test.stopTest();

        Assert.areEqual(200, [SELECT COUNT() FROM Maintenance_Request__c WHERE Due_Date__c = :Date.today().addDays(3)]);
        Assert.areEqual(200, [SELECT COUNT() FROM Maintenance_Request__c WHERE Vendor__c = :v.Id AND Status__c = 'Assigned']);
    }

    @IsTest
    static void cannotCloseWithoutCost() {
        List<Lease__c> leases = TestDataFactory.activeLeases(1, 'Chennai', 10000);
        Maintenance_Request__c mr = new Maintenance_Request__c(Unit__c = leases[0].Unit__c, Priority__c = 'Low');
        insert mr;
        mr.Status__c = 'Closed';
        try {
            update mr;
            Assert.fail('Closing without actual cost should fail');
        } catch (DmlException e) {
            Assert.isTrue(e.getMessage().contains('Enter the actual cost before closing'), e.getMessage());
        }
    }

    @IsTest
    static void escalationPublishedWhenThreeDaysOverdue() {
        List<Lease__c> leases = TestDataFactory.activeLeases(1, 'Chennai', 10000);
        Maintenance_Request__c mr = new Maintenance_Request__c(Unit__c = leases[0].Unit__c, Priority__c = 'Low');
        insert mr;
        mr.Due_Date__c = Date.today().addDays(-4);
        update mr;

        Test.startTest();
        Integer published = MaintenanceEscalationService.publishOverdue();
        new MaintenanceEscalationService().execute(null);
        Test.stopTest();

        Assert.areEqual(1, published);
    }
}
