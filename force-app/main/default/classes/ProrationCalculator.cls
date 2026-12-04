/** Called by the New Lease screen flow: rent for the first, partial month. */
public with sharing class ProrationCalculator {
    public class Request {
        @InvocableVariable(label='Monthly Rent' required=true)
        public Decimal monthlyRent;
        @InvocableVariable(label='Start Date' required=true)
        public Date startDate;
    }

    public class Result {
        @InvocableVariable(label='First Month Rent')
        public Decimal firstMonthRent;
        @InvocableVariable(label='Days Charged')
        public Integer daysCharged;
    }

    @InvocableMethod(label='Calculate Prorated Rent' description='Rent from the start date to the end of that month.' category='Nestora')
    public static List<Result> calculate(List<Request> requests) {
        List<Result> results = new List<Result>();
        for (Request r : requests) {
            Result res = new Result();
            res.firstMonthRent = BaseCharge.prorate(r.monthlyRent, r.startDate);
            res.daysCharged = r.startDate == null ? 0 : Date.daysInMonth(r.startDate.year(), r.startDate.month()) - r.startDate.day() + 1;
            results.add(res);
        }
        return results;
    }
}
