@IsTest
private class LeaseTriggerHandlerTest {
    @IsTest
    static void defaultsDepositToTwoMonths() {
        List<Lease__c> leases = TestDataFactory.activeLeases(1, 'Chennai', 12000);
        Assert.areEqual(24000, [SELECT Security_Deposit__c FROM Lease__c WHERE Id = :leases[0].Id].Security_Deposit__c);
    }

    @IsTest
    static void terminationCancelsFutureUnpaidInvoices() {
        List<Lease__c> leases = TestDataFactory.activeLeases(1, 'Chennai', 12000);
        Date nextMonth = Date.today().toStartOfMonth().addMonths(1);
        new RentInvoiceService().generate(leases, Date.today());
        new RentInvoiceService().generate(leases, nextMonth);

        Test.startTest();
        update new Lease__c(Id = leases[0].Id, Status__c = 'Terminated', Termination_Reason__c = 'Tenant moved out');
        Test.stopTest();

        Assert.areEqual(1, [SELECT COUNT() FROM Rent_Invoice__c], 'Only the current month remains');
        Assert.areEqual('Vacant', [SELECT Status__c FROM Unit__c WHERE Id = :leases[0].Unit__c].Status__c, 'Flow frees the unit');
    }

    @IsTest
    static void switchedOffByCustomSetting() {
        insert new Trigger_Settings__c(SetupOwnerId = UserInfo.getOrganizationId(), Lease_Trigger_Enabled__c = false);
        List<Lease__c> leases = TestDataFactory.activeLeases(1, 'Chennai', 12000);
        Assert.isNull([SELECT Security_Deposit__c FROM Lease__c WHERE Id = :leases[0].Id].Security_Deposit__c);
    }

    @IsTest
    static void leasingAgentSeesOnlyOwnCityLeases() {
        User agent;
        System.runAs(new User(Id = UserInfo.getUserId())) {
            agent = new User(
                Username = 'agent' + Crypto.getRandomInteger() + '@test.nestora.example.com',
                LastName = 'Agent', Email = 'agent@test.example.com', Alias = 'agnt',
                ProfileId = [SELECT Id FROM Profile WHERE Name = 'Nestora Staff'].Id,
                UserRoleId = [SELECT Id FROM UserRole WHERE DeveloperName = 'Leasing_Agent_Chennai'].Id,
                TimeZoneSidKey = 'Asia/Kolkata', LocaleSidKey = 'en_IN', LanguageLocaleKey = 'en_US', EmailEncodingKey = 'UTF-8');
            insert agent;
            insert new PermissionSetAssignment(AssigneeId = agent.Id,
                PermissionSetId = [SELECT Id FROM PermissionSet WHERE Name = 'Leasing_Agent'].Id);
        }
        Id chennaiQueue = [SELECT Id FROM Group WHERE Type = 'Queue' AND DeveloperName = 'Chennai_Leasing'].Id;
        List<Lease__c> chennai = TestDataFactory.buildLeases(TestDataFactory.units(TestDataFactory.property('Chennai').Id, 1, 10000), 'Active', Date.today());
        chennai[0].OwnerId = chennaiQueue;
        List<Lease__c> hyderabad = TestDataFactory.buildLeases(TestDataFactory.units(TestDataFactory.property('Hyderabad').Id, 1, 10000), 'Active', Date.today());
        insert chennai;
        insert hyderabad;

        System.runAs(agent) {
            List<Lease__c> visible = [SELECT Id FROM Lease__c];
            Assert.areEqual(1, visible.size(), 'Agent sees the Chennai queue lease only');
            Assert.areEqual(chennai[0].Id, visible[0].Id);
        }
    }
}
