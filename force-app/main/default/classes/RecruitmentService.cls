public with sharing class RecruitmentService {

    public class InvalidEmployerException extends Exception {}

    public static List<String> getConsultantNames(Id employerId) {

        if (employerId == null || employerId.getSObjectType() != Account.SObjectType) {
            throw new InvalidEmployerException('Invalid employer ID.');
        }

        List<Hiring__c> consultants = [select Consultant__r.Name from Hiring__c where Employer__c = :employerId];
        List<String> consultantNames = new List<String>();
        for (Hiring__c consultant : consultants) {
            consultantNames.add(consultant.Consultant__r.Name);
        }
        return consultantNames;
    }

    //getConsultantsByEmployer() gives back a map: employer Id → set of its consultant Ids. Extra: a version that takes a set of employer Ids.

    public static Map<id, set<id>> getConsultantsByEmployer() {
       
        List<Hiring__c> hiringRecords = [SELECT Employer__c, Consultant__c from Hiring__c];
        return groupConsultants(hiringRecords);
    }

    //Extra: a version that takes a set of employer Ids.
    public static Map<id, set<id>> getConsultantsByEmployer(set<id> employerIds) {
        
        List<Hiring__c> hiringRecords = [SELECT Employer__c, Consultant__c from Hiring__c where Employer__c in :employerIds];
        return groupConsultants(hiringRecords);
    }

    public static Map<Id, Set<Id>> groupConsultants(List<Hiring__c> hiringRecords) {
        Map<Id, Set<Id>> EmployerToConsultantsMap = new Map<Id, Set<Id>>();

        for(Hiring__c hiringRecord : hiringRecords) {
            if(!EmployerToConsultantsMap.containsKey(hiringRecord.Employer__c)) {
                EmployerToConsultantsMap.put(hiringRecord.Employer__c, new Set<Id>());
            }
            EmployerToConsultantsMap.get(hiringRecord.Employer__c).add(hiringRecord.Consultant__c);
        }
        return EmployerToConsultantsMap;
    }

    public static Integer countWorkingDays(Date startDate, Date endDate) {

        if (startDate == null || endDate == null) {
            throw new IllegalArgumentException('Dates cannot be null.');
        }

        // Swap dates if reversed
        if (startDate > endDate) {
            Date temp = startDate;
            startDate = endDate;
            endDate = temp;
        }

        Integer totalDays = startDate.daysBetween(endDate) - 1;

        if (totalDays <= 0) {
            return 0;
        }

        // Count working days in complete weeks
        Integer workingDays = (totalDays / 7) * 5;
        Integer remainingDays = Math.mod(totalDays, 7);

        Date monday = Date.newInstance(1900, 1, 1);

        // Check the remaining days
        for (Integer i = 1; i <= remainingDays; i++) {

            Date currentDate = startDate.addDays(i);

            Integer daysSinceMonday = monday.daysBetween(currentDate);

            Integer weekday = Math.mod(daysSinceMonday, 7);

            if (weekday < 5) {
                workingDays++;
            }
        }

        return workingDays;
    }

    private static Map<String, List<String>> objectCache;

    public static Map<String, List<String>> listOrgObjects() {


        if (objectCache != null) {
            return objectCache;
        }


        List<String> standardObjects = new List<String>();
        List<String> customObjects = new List<String>();


        Map<String, Schema.SObjectType> allObjects = Schema.getGlobalDescribe();


        for (String objectName : allObjects.keySet()) {


            Schema.SObjectType sObjectType = allObjects.get(objectName);
            Schema.DescribeSObjectResult describeResult = sObjectType.getDescribe();


            if (describeResult.isCustom()) {
                customObjects.add(objectName);
            } else {
                standardObjects.add(objectName);
            }
        }


        standardObjects.sort();
        customObjects.sort();


        objectCache = new Map<String, List<String>>{
            'Standard' => standardObjects,
            'Custom' => customObjects
        };


        return objectCache;
    }
}