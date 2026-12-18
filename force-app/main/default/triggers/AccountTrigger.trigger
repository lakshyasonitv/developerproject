trigger AccountTrigger on Account (after insert, after update) {

    List<Id> accountIds = new List<Id>();

    for (Account employer : Trigger.new) {

        if (String.isBlank(employer.BillingPostalCode)) {
            continue;
        }

        if (Trigger.isInsert) {

            accountIds.add(employer.Id);

        } else if (Trigger.isUpdate) {

            Account oldEmployer =
                Trigger.oldMap.get(employer.Id);

            if (employer.BillingPostalCode !=
                oldEmployer.BillingPostalCode ||

                employer.BillingCountry !=
                oldEmployer.BillingCountry) {

                accountIds.add(employer.Id);
            }
        }
    }

    if (!accountIds.isEmpty()) {

        AsyncOptions options = new AsyncOptions();

        options.MaximumQueueableStackDepth = 10;

        System.enqueueJob(
            new PostalCodeQueueable(accountIds),
            options
        );
    }
}