trigger ConsultantHiredTrigger on Consultant_Hired__e (after insert) {

    Map<String, Hire_Log__c> hireLogs =
        new Map<String, Hire_Log__c>();

    for (Consultant_Hired__e event : Trigger.new) {

        Hire_Log__c hireLog = new Hire_Log__c(
            Hiring_ID__c = event.Hiring_ID__c,
            Consultant__c = event.Consultant_ID__c,
            Employer__c = event.Employer_ID__c,
            Position__c = event.Position_ID__c,
            Hire_Date__c = event.Hire_Date__c
        );

        hireLogs.put(event.Hiring_ID__c, hireLog);
    }

    if (!hireLogs.isEmpty()) {

        List<Hire_Log__c> records = hireLogs.values();

        upsert as system records Hiring_ID__c;
    }
}