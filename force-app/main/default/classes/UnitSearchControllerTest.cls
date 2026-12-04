@IsTest
private class UnitSearchControllerTest {
    @IsTest
    static void filtersVacantUnits() {
        Property__c chennai = TestDataFactory.property('Chennai');
        Property__c hyd = TestDataFactory.property('Hyderabad');
        TestDataFactory.units(chennai.Id, 3, 12000);
        TestDataFactory.units(hyd.Id, 2, 30000);

        Assert.areEqual(5, UnitSearchController.searchUnits(null, null, null, null, null).size());
        Assert.areEqual(3, UnitSearchController.searchUnits('Chennai', '', null, null, null).size());
        Assert.areEqual(2, UnitSearchController.searchUnits('', '2BHK', 20000, 40000, null).size());
        Assert.areEqual(2, UnitSearchController.searchUnits(null, null, null, null, hyd.Id).size());
        Assert.areEqual(0, UnitSearchController.searchUnits('Mysuru', null, null, null, null).size());
    }

    @IsTest
    static void optionsIncludeAllChoice() {
        UnitSearchController.FilterOptions o = UnitSearchController.getFilterOptions();
        Assert.areEqual('', o.cities[0].value);
        Assert.isTrue(o.cities.size() > 1);
        Assert.isTrue(o.unitTypes.size() > 1);
    }

    @IsTest
    static void reserveOnlyVacantUnits() {
        Unit__c u = TestDataFactory.units(TestDataFactory.property('Chennai').Id, 1, 12000)[0];
        Assert.areEqual('Reserved', UnitSearchController.reserveUnit(u.Id).Status__c);
        try {
            UnitSearchController.reserveUnit(u.Id);
            Assert.fail('Second reservation should fail');
        } catch (AuraHandledException e) {
            Assert.isNotNull(e);
        }
        try {
            UnitSearchController.reserveUnit(TestDataFactory.property('Chennai').Id);
            Assert.fail('Unknown unit should fail');
        } catch (Exception e) {
            Assert.isNotNull(e);
        }
    }
}
