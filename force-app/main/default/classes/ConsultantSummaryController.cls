public with sharing class ConsultantSummaryController {

    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getSummary(
        Id recordId, String fieldSetName
    ) {

        Id consultantId = recordId;

        // Get Consultant ID from Talent Review
        if (recordId.getSObjectType() == Talent_Review__c.SObjectType) {

            Talent_Review__c review = [
                SELECT Consultant__c
                FROM Talent_Review__c
                WHERE Id = :recordId
                WITH USER_MODE
            ];

            consultantId = review.Consultant__c;
        }

        // Get Consultant object information
        Schema.DescribeSObjectResult objectInfo =
            Consultant__c.SObjectType.getDescribe();

        // Get selected Field Set
        Schema.FieldSet fieldSet =
            objectInfo.fieldSets.getMap().get(fieldSetName);

        if (fieldSet == null) {
            throw new AuraHandledException('Field Set not found.');
        }

        List<String> fieldNames = new List<String>();

        List<Map<String, String>> fields =
            new List<Map<String, String>>();

        // Get field API names and labels
        for (Schema.FieldSetMember field : fieldSet.getFields()) {

            fieldNames.add(field.getFieldPath());

            fields.add(new Map<String, String>{
                'apiName' => field.getFieldPath(),
                'label' => field.getLabel()
            });
        }

        // Build dynamic SOQL
        String query = 'SELECT Id';

        if (!fieldNames.isEmpty()) {
            query += ', ' + String.join(fieldNames, ', ');
        }

        query += ' FROM Consultant__c WHERE Id = :consultantId';

        // Retrieve Consultant data
        List<SObject> records = Database.queryWithBinds(
            query,
            new Map<String, Object>{
                'consultantId' => consultantId
            },
            AccessLevel.USER_MODE
        );

        if (records.isEmpty()) {
            throw new AuraHandledException('Consultant not found.');
        }

        return new Map<String, Object>{
            'fields' => fields,
            'record' => records[0]
        };
    }
}