/**
 * Asks the payment gateway (Named Credential Payment_Mock) whether each invoice's payment reference
 * has cleared, then marks the invoice paid.
 */
public with sharing class PaymentStatusQueueable implements Queueable, Database.AllowsCallouts {
    private Set<Id> invoiceIds;

    public PaymentStatusQueueable(Set<Id> invoiceIds) {
        this.invoiceIds = invoiceIds;
    }

    public void execute(QueueableContext qc) {
        List<Rent_Invoice__c> toUpdate = new List<Rent_Invoice__c>();
        for (Rent_Invoice__c inv : [
            SELECT Id, Payment_Reference__c, Amount__c, Late_Fee__c
            FROM Rent_Invoice__c
            WHERE Id IN :invoiceIds AND Paid__c = false AND Payment_Reference__c != null
            LIMIT 100
        ]) {
            HttpRequest req = new HttpRequest();
            req.setEndpoint('callout:Payment_Mock/payments/' + EncodingUtil.urlEncode(inv.Payment_Reference__c, 'UTF-8'));
            req.setMethod('GET');
            req.setTimeout(10000);
            try {
                HttpResponse res = new Http().send(req);
                if (res.getStatusCode() != 200) {
                    continue;
                }
                Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                if ('PAID'.equals(body.get('status'))) {
                    inv.Paid__c = true;
                    inv.Amount_Paid__c = body.containsKey('amount') ? Decimal.valueOf(String.valueOf(body.get('amount'))) : inv.Amount__c + inv.Late_Fee__c;
                    inv.Payment_Date__c = body.containsKey('paidOn') ? Date.valueOf(String.valueOf(body.get('paidOn'))) : Date.today();
                    toUpdate.add(inv);
                }
            } catch (Exception e) {
                System.debug(LoggingLevel.WARN, 'Payment lookup failed for ' + inv.Id + ': ' + e.getMessage());
            }
        }
        update toUpdate;
    }
}
