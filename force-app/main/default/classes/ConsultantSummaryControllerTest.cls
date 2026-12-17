@isTest
public class ConsultantSummaryControllerTest {

    @isTest
    static void testConsultantSummary() {

        Consultant__c consultant = new Consultant__c(
            First_Name__c = 'John',
            Last_Name__c = 'Sharma',
            Email__c = 'john.test@example.com',
            DOB__c = Date.newInstance(1998, 1, 1),
            Gender__c = 'Male',
            Education__c = 'BTech',
            Years_of_Experience__c = 5,
            Certifications__c = 3
        );

        insert consultant;

        Test.startTest();

        Map<String, Object> result =
            ConsultantSummaryController.getSummary(
                consultant.Id,
                'Consultant_Summary'
            );

        Test.stopTest();

        SObject record = (SObject) result.get('record');

        System.assertEquals(
            5, record.get('Years_of_Experience__c'),
            'Experience should be 5'
        );

        System.assertEquals(
            3, record.get('Certifications__c'),
            'Certifications should be 3'
        );
    }

    @isTest
    static void testTalentReviewSummary() {

        Consultant__c consultant = new Consultant__c(
            First_Name__c = 'Rahul',
            Last_Name__c = 'Sharma',
            Email__c = 'rahul.test@example.com',
            DOB__c = Date.newInstance(1998, 1, 1),
            Gender__c = 'Male',
            Education__c = 'BTech',
            Years_of_Experience__c = 4
        );

        insert consultant;

        Account employer = new Account(
            Name = 'Test Employer'
        );

        insert employer;

        Talent_Review__c review = new Talent_Review__c(
            Consultant__c = consultant.Id,
            Employer__c = employer.Id,
            Review_Year__c = 2026,
            Status__c = 'Active'
        );

        insert review;

        Test.startTest();

        Map<String, Object> result =
            ConsultantSummaryController.getSummary(
                review.Id,
                'Consultant_Summary'
            );

        Test.stopTest();

        SObject record = (SObject) result.get('record');

        System.assertEquals(
            consultant.Id, record.get('Id'),
            'Related Consultant should be returned'
        );
    }

    @isTest
    static void testInvalidFieldSet() {

        Consultant__c consultant = new Consultant__c(
            First_Name__c = 'Test',
            Last_Name__c = 'Consultant',
            Email__c = 'invalid.test@example.com',
            DOB__c = Date.newInstance(1998, 1, 1)
        );

        insert consultant;

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            ConsultantSummaryController.getSummary(
                consultant.Id,
                'Invalid_Field_Set'
            );
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(
            true, exceptionThrown,
            'Invalid Field Set should throw an exception'
        );
    }

    @isTest
    static void testFieldSetPicklist() {

        ConsultantFieldSetPicklist picklist =
            new ConsultantFieldSetPicklist();

        Test.startTest();

        VisualEditor.DataRow defaultValue =
            picklist.getDefaultValue();

        VisualEditor.DynamicPickListRows values =
            picklist.getValues();

        Test.stopTest();

        System.assertNotEquals(
            null, defaultValue,
            'Default value should be returned'
        );

        System.assertNotEquals(
            null, values,
            'Field Set options should be returned'
        );
    }
}