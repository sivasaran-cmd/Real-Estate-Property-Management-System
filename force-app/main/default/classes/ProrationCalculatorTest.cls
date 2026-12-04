@IsTest
private class ProrationCalculatorTest {
    @IsTest
    static void halfMonth() {
        ProrationCalculator.Request r = new ProrationCalculator.Request();
        r.monthlyRent = 31000;
        r.startDate = Date.newInstance(2026, 12, 16);
        ProrationCalculator.Result res = ProrationCalculator.calculate(new List<ProrationCalculator.Request>{ r })[0];
        Assert.areEqual(16, res.daysCharged);
        Assert.areEqual(16000, res.firstMonthRent);
    }

    @IsTest
    static void firstOfMonthIsFullRent() {
        Assert.areEqual(20000, BaseCharge.prorate(20000, Date.newInstance(2027, 2, 1)));
        Assert.areEqual(0, BaseCharge.prorate(null, Date.today()));
        Assert.areEqual(0, BaseCharge.roundRupees(null));
    }

    @IsTest
    static void triggerBypassSkipsHandler() {
        TriggerHandler.bypass('LeaseTriggerHandler');
        List<Lease__c> leases = TestDataFactory.activeLeases(1, 'Chennai', 12000);
        TriggerHandler.clearBypass('LeaseTriggerHandler');
        Assert.isNull([SELECT Security_Deposit__c FROM Lease__c WHERE Id = :leases[0].Id].Security_Deposit__c);
    }
}
