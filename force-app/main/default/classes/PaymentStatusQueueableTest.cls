@IsTest
private class PaymentStatusQueueableTest {
    private class GatewayMock implements HttpCalloutMock {
        private Integer code;
        private String body;
        GatewayMock(Integer code, String body) {
            this.code = code;
            this.body = body;
        }
        public HttpResponse respond(HttpRequest req) {
            Assert.isTrue(req.getEndpoint().startsWith('callout:Payment_Mock/payments/'));
            HttpResponse res = new HttpResponse();
            res.setStatusCode(code);
            res.setBody(body);
            return res;
        }
    }

    private static Rent_Invoice__c invoice() {
        List<Lease__c> leases = TestDataFactory.activeLeases(1, 'Chennai', 15000);
        return new RentInvoiceService().generate(leases, Date.today())[0];
    }

    @IsTest
    static void paidReferenceMarksInvoicePaid() {
        Rent_Invoice__c inv = invoice();
        Test.setMock(HttpCalloutMock.class, new GatewayMock(200, '{"status":"PAID","amount":15000,"paidOn":"2026-12-03"}'));

        Test.startTest();
        update new Rent_Invoice__c(Id = inv.Id, Payment_Reference__c = 'UPI-123456'); // trigger enqueues the job
        Test.stopTest();

        Rent_Invoice__c after = [SELECT Paid__c, Amount_Paid__c, Payment_Date__c FROM Rent_Invoice__c WHERE Id = :inv.Id];
        Assert.isTrue(after.Paid__c);
        Assert.areEqual(15000, after.Amount_Paid__c);
        Assert.areEqual(Date.newInstance(2026, 12, 3), after.Payment_Date__c);
    }

    @IsTest
    static void pendingOrErrorLeavesInvoiceUnpaid() {
        Rent_Invoice__c inv = invoice();
        update new Rent_Invoice__c(Id = inv.Id, Payment_Reference__c = 'UPI-999');
        Test.setMock(HttpCalloutMock.class, new GatewayMock(200, '{"status":"PENDING"}'));
        Test.startTest();
        System.enqueueJob(new PaymentStatusQueueable(new Set<Id>{ inv.Id }));
        Test.stopTest();
        Assert.isFalse([SELECT Paid__c FROM Rent_Invoice__c WHERE Id = :inv.Id].Paid__c);
    }

    @IsTest
    static void gatewayErrorIsIgnored() {
        Rent_Invoice__c inv = invoice();
        update new Rent_Invoice__c(Id = inv.Id, Payment_Reference__c = 'UPI-500');
        Test.setMock(HttpCalloutMock.class, new GatewayMock(500, 'error'));
        Test.startTest();
        System.enqueueJob(new PaymentStatusQueueable(new Set<Id>{ inv.Id }));
        Test.stopTest();
        Assert.isFalse([SELECT Paid__c FROM Rent_Invoice__c WHERE Id = :inv.Id].Paid__c);
    }

    @IsTest
    static void fullPaymentEnteredByHandIsMarkedPaid() {
        Rent_Invoice__c inv = invoice();
        update new Rent_Invoice__c(Id = inv.Id, Amount_Paid__c = 15000);
        Rent_Invoice__c after = [SELECT Paid__c, Payment_Date__c FROM Rent_Invoice__c WHERE Id = :inv.Id];
        Assert.isTrue(after.Paid__c);
        Assert.areEqual(Date.today(), after.Payment_Date__c);
    }
}
