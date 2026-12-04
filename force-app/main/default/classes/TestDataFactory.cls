/** Builds owners, vendors, properties, units, tenants and leases for tests. */
@IsTest
public class TestDataFactory {
    private static Integer seq = 0;

    private static Integer next() {
        return ++seq;
    }

    public static Id recordTypeId(String developerName) {
        return Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get(developerName).getRecordTypeId();
    }

    public static Account owner() {
        Account a = new Account(Name = 'Test Owner ' + next(), RecordTypeId = recordTypeId('Owner'));
        insert a;
        return a;
    }

    public static Account vendor(String category, String city, Boolean active) {
        Account a = new Account(Name = 'Test Vendor ' + next(), RecordTypeId = recordTypeId('Vendor'),
            Service_Category__c = category, Service_City__c = city, Active_Vendor__c = active, Vendor_Rating__c = 4);
        insert a;
        return a;
    }

    public static Property__c property(String city) {
        Property__c p = new Property__c(Name = 'Test Property ' + next(), Region__c = 'South', City__c = city,
            Property_Type__c = 'Residential', Owner__c = owner().Id);
        insert p;
        return p;
    }

    public static List<Unit__c> units(Id propertyId, Integer count, Decimal rent) {
        List<Unit__c> units = new List<Unit__c>();
        for (Integer i = 0; i < count; i++) {
            units.add(new Unit__c(Property__c = propertyId, Unit_Code__c = 'TU-' + next() + '-' + i,
                Unit_Type__c = '2BHK', Monthly_Rent__c = rent, Status__c = 'Vacant'));
        }
        insert units;
        return units;
    }

    public static List<Contact> tenants(Integer count) {
        List<Contact> tenants = new List<Contact>();
        for (Integer i = 0; i < count; i++) {
            Integer n = next();
            tenants.add(new Contact(FirstName = 'Tenant', LastName = 'T' + n, Contact_Type__c = 'Tenant',
                Email = 'tenant' + n + '@test.example.com', MobilePhone = '+91 70000 ' + String.valueOf(n).leftPad(5, '0')));
        }
        insert tenants;
        return tenants;
    }

    /** One lease per unit, each with its own tenant. Not inserted, so tests can change fields first. */
    public static List<Lease__c> buildLeases(List<Unit__c> units, String status, Date startDate) {
        List<Contact> people = tenants(units.size());
        List<Lease__c> leases = new List<Lease__c>();
        for (Integer i = 0; i < units.size(); i++) {
            leases.add(new Lease__c(Unit__c = units[i].Id, Tenant__c = people[i].Id, Status__c = status,
                Start_Date__c = startDate, End_Date__c = startDate.addDays(364), Monthly_Rent__c = units[i].Monthly_Rent__c));
        }
        return leases;
    }

    public static List<Lease__c> activeLeases(Integer count, String city, Decimal rent) {
        List<Lease__c> leases = buildLeases(units(property(city).Id, count, rent), 'Active', Date.today().toStartOfMonth().addMonths(-2));
        insert leases;
        return [SELECT Id, Name, Unit__c, Tenant__c, Monthly_Rent__c, Start_Date__c, End_Date__c, Status__c FROM Lease__c WHERE Id IN :leases];
    }
}
