trigger HiringTrigger on Hiring__c (after insert) {

    Map<Id, Integer> hiringCounts = new Map<Id, Integer>();

    List<Consultant_Hired__e> events =
        new List<Consultant_Hired__e>();

    for (Hiring__c hiring : Trigger.new) {

        Id positionId = hiring.Position__c;

        if (positionId != null) {

            if (!hiringCounts.containsKey(positionId)) {
                hiringCounts.put(positionId, 0);
            }

            hiringCounts.put(
                positionId,
                hiringCounts.get(positionId) + 1
            );
        }

        events.add(new Consultant_Hired__e(
            Hiring_ID__c = hiring.Id,
            Consultant_ID__c = hiring.Consultant__c,
            Employer_ID__c = hiring.Employer__c,
            Position_ID__c = hiring.Position__c,
            Hire_Date__c = hiring.Hire_Date__c
        ));
    }

    if (!hiringCounts.isEmpty()) {
        System.enqueueJob(
            new ReduceOpeningsQueueable(hiringCounts)
        );
    }

    List<Database.SaveResult> results =
        EventBus.publish(events);

    for (Integer i = 0; i < results.size(); i++) {
        if (!results[i].isSuccess()) {
            Trigger.new[i].addError(
                results[i].getErrors()[0].getMessage()
            );
        }
    }
}