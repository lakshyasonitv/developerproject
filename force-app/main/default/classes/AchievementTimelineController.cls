public with sharing class AchievementTimelineController {

    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getAchievements(
        Id recordId,
        String headerFieldSet,
        String scoresFieldSet,
        String detailsFieldSet,
        String sortOrder
    ) {
        return getTimeline(
            recordId, 'Achievement__c', '', 'Date__c',
            headerFieldSet, scoresFieldSet, detailsFieldSet,
            sortOrder
        );
    }


    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getTimeline(
        Id recordId,
        String objectApiName,
        String recordTypeName,
        String dateField,
        String headerFieldSet,
        String scoresFieldSet,
        String detailsFieldSet,
        String sortOrder
    ) {

        Id consultantId = recordId;

        // Get Consultant from Talent Review
        if (recordId.getSObjectType() == Talent_Review__c.SObjectType) {
            Talent_Review__c review = [
                SELECT Consultant__c
                FROM Talent_Review__c
                WHERE Id = :recordId
                WITH USER_MODE
            ];

            consultantId = review.Consultant__c;
        }

        // Validate object
        if (objectApiName != 'Achievement__c' &&
            objectApiName != 'Review_Feedback__c') {
            throw new AuraHandledException('Invalid object.');
        }

        Schema.DescribeSObjectResult obj =
            Schema.getGlobalDescribe().get(objectApiName).getDescribe();

        // Validate date field
        Schema.SObjectField dateInfo = obj.fields.getMap().get(dateField);

        if (dateInfo == null ||
            (dateInfo.getDescribe().getType() != Schema.DisplayType.Date &&
             dateInfo.getDescribe().getType() != Schema.DisplayType.DateTime)) {
            throw new AuraHandledException('Invalid date field.');
        }

        Set<String> fieldNames = new Set<String>{'Id', 'Name', dateField};
        Boolean isEmployerFeedback =
    objectApiName == 'Review_Feedback__c' &&
    recordTypeName == 'Employer_Feedback';

if (isEmployerFeedback) {

    fieldNames.addAll(new Set<String>{
        'Technical_Skill_Rating__c',
        'Communication_Rating__c',
        'Teamwork_Rating__c',
        'Client_Impact_Rating__c',
        'Overall_Rating__c'
    });
}

        // Get Field Sets
        List<Map<String, String>> header =
            getFields(obj, headerFieldSet, fieldNames);

        List<Map<String, String>> scores =
            getFields(obj, scoresFieldSet, fieldNames);

        List<Map<String, String>> details =
            getFields(obj, detailsFieldSet, fieldNames);

        // Build query
        String query = 'SELECT ' +
            String.join(new List<String>(fieldNames), ', ') +
            ' FROM ' + objectApiName +
            ' WHERE Consultant__c = :consultantId';

        // Filter by Record Type if provided
        if (!String.isBlank(recordTypeName)) {
            query += ' AND RecordType.DeveloperName = :recordTypeName';
        }

        sortOrder = sortOrder == 'ASC' ? 'ASC' : 'DESC';

        query += ' ORDER BY ' + dateField + ' ' +
            sortOrder + ' NULLS LAST, Id ASC';

        List<SObject> records = Database.queryWithBinds(
            query,
            new Map<String, Object>{
                'consultantId' => consultantId,
                'recordTypeName' => recordTypeName
            },
            AccessLevel.USER_MODE
        );

        Map<Id, Integer> achievementCounts = new Map<Id, Integer>();

if (isEmployerFeedback && !records.isEmpty()) {

    Set<Id> feedbackIds = new Set<Id>();

    for (SObject record : records) {
        feedbackIds.add(record.Id);
    }

    for (AggregateResult result : [
        SELECT Feedback__c, COUNT(Id) total
        FROM Achievement__c
        WHERE Feedback__c IN :feedbackIds
        WITH USER_MODE
        GROUP BY Feedback__c
    ]) {

        achievementCounts.put(
            (Id) result.get('Feedback__c'),
            (Integer) result.get('total')
        );
    }
}

        return new Map<String, Object>{
    'records' => records,
    'headerFields' => header,
    'scoresFields' => scores,
    'detailsFields' => details,
    'achievementCounts' => achievementCounts,
    'consultantId' => consultantId
};
    }


    private static List<Map<String, String>> getFields(
        Schema.DescribeSObjectResult obj,
        String fieldSetName,
        Set<String> fieldNames
    ) {

        List<Map<String, String>> fields =
            new List<Map<String, String>>();

        if (String.isBlank(fieldSetName) || fieldSetName == 'NONE') {
            return fields;
        }

        Schema.FieldSet fieldSet =
            obj.fieldSets.getMap().get(fieldSetName);

        if (fieldSet == null) {
            throw new AuraHandledException('Field Set not found.');
        }

        for (Schema.FieldSetMember field : fieldSet.getFields()) {

            String name = field.getFieldPath();
            fieldNames.add(name);

            Schema.SObjectField fieldInfo =
                obj.fields.getMap().get(name);

            fields.add(new Map<String, String>{
                'apiName' => name,
                'label' => field.getLabel(),
                'helpText' => fieldInfo == null ? '' :
                    fieldInfo.getDescribe().getInlineHelpText()
            });
        }

        return fields;
    }
}