@IsTest
private class NestoraShowcaseControllerTest {
    @IsTest
    static void totalsAndVacantList() {
        Property__c p = TestDataFactory.property('Chennai');
        List<Unit__c> units = TestDataFactory.units(p.Id, 4, 12000);
        units[0].Status__c = 'Occupied';
        update units[0];

        NestoraShowcaseController c = new NestoraShowcaseController();

        Assert.areEqual(1, c.totalProperties);
        Assert.areEqual(4, c.totalUnits);
        Assert.areEqual(1, c.occupiedUnits);
        Assert.areEqual(3, c.vacantUnits);
        Assert.areEqual(25.0, c.occupancyPct);
        Assert.areEqual(1, c.cities.size());
        Assert.areEqual(3, c.vacant.size());
        Assert.isNotNull(c.lastUpdated);
        Assert.areEqual(0, NestoraShowcaseController.percent(1, 0));
    }
}
