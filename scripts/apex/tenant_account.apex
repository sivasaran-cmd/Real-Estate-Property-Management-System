// Puts every tenant contact under the shared "Nestora Tenants" account so leasing staff can see them.
// Safe to run again.
Id rt = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Tenant_Group').getRecordTypeId();
List<Account> found = [SELECT Id FROM Account WHERE Name = 'Nestora Tenants' LIMIT 1];
Account tenants = found.isEmpty() ? new Account(Name = 'Nestora Tenants', RecordTypeId = rt, Description = 'All tenant contacts. Shared with leasing staff by the Nestora Accounts to Staff sharing rule.') : found[0];
upsert tenants;
List<Contact> toMove = [SELECT Id FROM Contact WHERE Contact_Type__c = 'Tenant' AND (AccountId = null OR AccountId != :tenants.Id)];
for (Contact c : toMove) c.AccountId = tenants.Id;
update toMove;
System.debug('NESTORA tenants account ' + tenants.Id + ', moved ' + toMove.size() + ', total tenants ' + [SELECT COUNT() FROM Contact WHERE AccountId = :tenants.Id]);
