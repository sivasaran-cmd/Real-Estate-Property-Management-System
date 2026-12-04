/**
 * Model layer for the unitSearch LWC. with sharing: users only find units in properties they can see.
 */
public with sharing class UnitSearchController {
    public class Option {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
        Option(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }

    public class FilterOptions {
        @AuraEnabled public List<Option> cities = new List<Option>();
        @AuraEnabled public List<Option> unitTypes = new List<Option>();
    }

    @AuraEnabled(cacheable=true)
    public static FilterOptions getFilterOptions() {
        FilterOptions result = new FilterOptions();
        result.cities.add(new Option('All cities', ''));
        for (Schema.PicklistEntry e : Property__c.City__c.getDescribe().getPicklistValues()) {
            if (e.isActive()) {
                result.cities.add(new Option(e.getLabel(), e.getValue()));
            }
        }
        result.unitTypes.add(new Option('All types', ''));
        for (Schema.PicklistEntry e : Unit__c.Unit_Type__c.getDescribe().getPicklistValues()) {
            if (e.isActive()) {
                result.unitTypes.add(new Option(e.getLabel(), e.getValue()));
            }
        }
        return result;
    }

    @AuraEnabled(cacheable=true)
    public static List<Unit__c> searchUnits(String city, String unitType, Decimal minRent, Decimal maxRent, String propertyId) {
        String status = 'Vacant';
        String query = 'SELECT Id, Name, Unit_Code__c, Unit_Type__c, Floor__c, Area_Sq_Ft__c, Monthly_Rent__c, Furnishing__c, '
            + 'Property__c, Property__r.Name, Property__r.City__c FROM Unit__c WHERE Status__c = :status';
        if (String.isNotBlank(city)) {
            query += ' AND Property__r.City__c = :city';
        }
        if (String.isNotBlank(unitType)) {
            query += ' AND Unit_Type__c = :unitType';
        }
        if (minRent != null) {
            query += ' AND Monthly_Rent__c >= :minRent';
        }
        if (maxRent != null) {
            query += ' AND Monthly_Rent__c <= :maxRent';
        }
        if (String.isNotBlank(propertyId)) {
            query += ' AND Property__c = :propertyId';
        }
        query += ' ORDER BY Monthly_Rent__c ASC LIMIT 60';
        return Database.queryWithBinds(query, new Map<String, Object>{
            'status' => status, 'city' => city, 'unitType' => unitType,
            'minRent' => minRent, 'maxRent' => maxRent, 'propertyId' => propertyId
        }, AccessLevel.USER_MODE);
    }

    @AuraEnabled
    public static Unit__c reserveUnit(Id unitId) {
        List<Unit__c> units = [SELECT Id, Name, Unit_Code__c, Status__c FROM Unit__c WHERE Id = :unitId WITH USER_MODE LIMIT 1];
        if (units.isEmpty()) {
            throw new AuraHandledException('Unit not found or you do not have access to it.');
        }
        Unit__c u = units[0];
        if (u.Status__c != 'Vacant') {
            throw new AuraHandledException(u.Unit_Code__c + ' is no longer vacant (' + u.Status__c + ').');
        }
        u.Status__c = 'Reserved';
        try {
            Database.update(u, AccessLevel.USER_MODE);
        } catch (Exception e) {
            throw new AuraHandledException('Could not reserve ' + u.Unit_Code__c + ': ' + e.getMessage());
        }
        return u;
    }
}
