public with sharing class PostalCodeQueueable
    implements Queueable, Database.AllowsCallouts {

    private List<Id> accountIds;

    public PostalCodeQueueable(List<Id> accountIds) {
        this.accountIds = accountIds;
    }

    public void execute(QueueableContext context) {

        List<Id> currentIds = new List<Id>();
        List<Id> remainingIds = new List<Id>();

        for (Integer i = 0; i < accountIds.size(); i++) {

            if (i < 20) {
                currentIds.add(accountIds[i]);
            } else {
                remainingIds.add(accountIds[i]);
            }
        }

        List<Account> accounts = [
            SELECT Id, BillingPostalCode, BillingCountry,
                   BillingCity, BillingState
            FROM Account
            WHERE Id IN :currentIds
            WITH USER_MODE
        ];

        List<Account> accountsToUpdate = new List<Account>();

        List<Integration_Log__c> logs =
            new List<Integration_Log__c>();

        Map<Id, Account> originalAccounts =
            new Map<Id, Account>(accounts);

        // Perform all callouts first.
        for (Account employer : accounts) {

            if (String.isBlank(employer.BillingPostalCode)) {
                continue;
            }

            PostalCodeService.LookupResult result =
                PostalCodeService.lookup(
                    employer.BillingPostalCode,
                    employer.BillingCountry
                );

            if (result.success) {

                accountsToUpdate.add(new Account(
                    Id = employer.Id,
                    BillingCity = result.city,
                    BillingState = result.state
                ));

            } else {

                logs.add(new Integration_Log__c(
                    Employer__c = employer.Id,
                    Postal_Code__c = employer.BillingPostalCode,
                    Country__c = employer.BillingCountry,
                    Status_Code__c = result.statusCode,
                    Error_Type__c = result.errorType,
                    Error_Message__c = result.errorMessage
                ));
            }
        }

        // Check that the address has not changed
        // while the callouts were running.

        Map<Id, Account> latestAccounts =
            new Map<Id, Account>([
                SELECT Id, BillingPostalCode, BillingCountry,
                       BillingCity, BillingState
                FROM Account
                WHERE Id IN :currentIds
                WITH USER_MODE
                FOR UPDATE
            ]);

        List<Account> validUpdates = new List<Account>();

        for (Account employer : accountsToUpdate) {

            Account original = originalAccounts.get(employer.Id);
            Account latest = latestAccounts.get(employer.Id);

            if (latest != null &&
                original.BillingPostalCode == latest.BillingPostalCode &&
                original.BillingCountry == latest.BillingCountry &&
                original.BillingCity == latest.BillingCity &&
                original.BillingState == latest.BillingState) {

                validUpdates.add(employer);
            }
        }

        // Perform database operations after all callouts.

        if (!validUpdates.isEmpty()) {

            List<Database.SaveResult> results =
                Database.update(
                    validUpdates,
                    false,
                    AccessLevel.USER_MODE
                );

            for (Integer i = 0; i < results.size(); i++) {

                if (!results[i].isSuccess()) {

                    Account original =
                        originalAccounts.get(validUpdates[i].Id);

                    logs.add(new Integration_Log__c(
                        Employer__c = original.Id,
                        Postal_Code__c = original.BillingPostalCode,
                        Country__c = original.BillingCountry,
                        Error_Type__c = 'Unexpected Error',
                        Error_Message__c =
                            results[i].getErrors()[0].getMessage()
                    ));
                }
            }
        }

        if (!logs.isEmpty()) {
            insert as user logs;
        }

        // Process the remaining accounts.
        if (!remainingIds.isEmpty()) {

            System.enqueueJob(
                new PostalCodeQueueable(remainingIds)
            );
        }
    }
}