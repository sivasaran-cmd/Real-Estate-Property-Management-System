/**
 * Read-only data for the public Nestora Showcase site page.
 * Runs without sharing because site guests have no record access; it only returns
 * portfolio totals and vacant-unit listings, never tenant, owner or payment details.
 */
public without sharing class NestoraShowcaseController {
    public class CityRow {
        public String city { get; set; }
        public Integer properties { get; set; }
        public Integer units { get; set; }
        public Integer occupied { get; set; }
        public Decimal occupancyPct { get; set; }
    }

    public Integer totalProperties { get; private set; }
    public Integer totalUnits { get; private set; }
    public Integer occupiedUnits { get; private set; }
    public Integer vacantUnits { get; private set; }
    public Decimal occupancyPct { get; private set; }
    public Integer activeLeases { get; private set; }
    public Integer openRequests { get; private set; }
    public List<CityRow> cities { get; private set; }
    public List<Unit__c> vacant { get; private set; }
    public String lastUpdated { get; private set; }

    public NestoraShowcaseController() {
        totalProperties = [SELECT COUNT() FROM Property__c];
        totalUnits = [SELECT COUNT() FROM Unit__c];
        occupiedUnits = [SELECT COUNT() FROM Unit__c WHERE Status__c = 'Occupied'];
        vacantUnits = [SELECT COUNT() FROM Unit__c WHERE Status__c = 'Vacant'];
        occupancyPct = percent(occupiedUnits, totalUnits);
        activeLeases = [SELECT COUNT() FROM Lease__c WHERE Status__c IN ('Active', 'Renewal Due')];
        openRequests = [SELECT COUNT() FROM Maintenance_Request__c WHERE Status__c NOT IN ('Closed', 'Rejected')];

        Map<String, CityRow> byCity = new Map<String, CityRow>();
        for (AggregateResult ar : [SELECT City__c city, COUNT(Id) n, SUM(Total_Units__c) u, SUM(Occupied_Units__c) o
                                   FROM Property__c GROUP BY City__c ORDER BY City__c]) {
            CityRow r = new CityRow();
            r.city = (String) ar.get('city');
            r.properties = (Integer) ar.get('n');
            r.units = ((Decimal) ar.get('u')).intValue();
            r.occupied = ((Decimal) ar.get('o')).intValue();
            r.occupancyPct = percent(r.occupied, r.units);
            byCity.put(r.city, r);
        }
        cities = byCity.values();

        vacant = [SELECT Unit_Code__c, Unit_Type__c, Area_Sq_Ft__c, Furnishing__c, Monthly_Rent__c,
                         Property__r.Name, Property__r.City__c
                  FROM Unit__c WHERE Status__c = 'Vacant' ORDER BY Monthly_Rent__c ASC LIMIT 24];
        lastUpdated = System.now().format('d MMM yyyy, h:mm a', 'Asia/Kolkata') + ' IST';
    }

    @TestVisible
    private static Decimal percent(Integer part, Integer whole) {
        if (whole == null || whole == 0 || part == null) {
            return 0;
        }
        return (Decimal.valueOf(part) * 100 / whole).setScale(1, System.RoundingMode.HALF_UP);
    }
}
