@isTest
public class AchievementTimelineControllerTest {

    private static Consultant__c createConsultant() {

        Consultant__c consultant = new Consultant__c(
            First_Name__c = 'John',
            Last_Name__c = 'Sharma',
            Email__c = 'john.timeline@example.com',
            DOB__c = Date.newInstance(1998, 1, 1),
            Gender__c = 'Male',
            Education__c = 'BTech'
        );

        insert consultant;

        return consultant;
    }

    @isTest
    static void testAchievementSorting() {

        Consultant__c consultant = createConsultant();

        List<Achievement__c> achievements =
            new List<Achievement__c>();

        for (Integer year = 2024; year <= 2026; year++) {

            achievements.add(new Achievement__c(
                Consultant__c = consultant.Id,
                Date__c = Date.newInstance(year, 7, 15),
                Pillars__c = 'Technical Skill;Teamwork',
                Assessment__c = 'Meets Expectations',
                Details__c = 'Test Achievement',
                Note__c = 'Test Note'
            ));
        }

        insert achievements;

        Test.startTest();

        Map<String, Object> descendingResult =
            AchievementTimelineController.getAchievements(
                consultant.Id,
                'Achievement_Header',
                'Achievement_Scores',
                'Achievement_Details',
                'DESC'
            );

        Map<String, Object> ascendingResult =
            AchievementTimelineController.getAchievements(
                consultant.Id,
                'Achievement_Header',
                'Achievement_Scores',
                'Achievement_Details',
                'ASC'
            );

        Test.stopTest();

        List<SObject> descendingRecords =
            (List<SObject>) descendingResult.get('records');

        List<SObject> ascendingRecords =
            (List<SObject>) ascendingResult.get('records');

        System.assertEquals(3, descendingRecords.size());
        System.assertEquals(3, ascendingRecords.size());

        System.assertEquals(
            Date.newInstance(2026, 7, 15),
            descendingRecords[0].get('Date__c')
        );

        System.assertEquals(
            Date.newInstance(2024, 7, 15),
            ascendingRecords[0].get('Date__c')
        );
    }

    @isTest
    static void testTalentReviewContext() {

        Consultant__c consultant = createConsultant();

        Account employer = new Account(
            Name = 'Timeline Test Employer'
        );

        insert employer;

        Talent_Review__c review = new Talent_Review__c(
            Consultant__c = consultant.Id,
            Employer__c = employer.Id,
            Review_Year__c = 2026,
            Status__c = 'Active'
        );

        insert review;

        Achievement__c achievement = new Achievement__c(
            Consultant__c = consultant.Id,
            Date__c = Date.newInstance(2026, 7, 15),
            Pillars__c = 'Technical Skill',
            Assessment__c = 'Meets Expectations',
            Details__c = 'Test Achievement'
        );

        insert achievement;

        Test.startTest();

        Map<String, Object> result =
            AchievementTimelineController.getAchievements(
                review.Id,
                'Achievement_Header',
                'Achievement_Scores',
                'Achievement_Details',
                'DESC'
            );

        Test.stopTest();

        List<SObject> records =
            (List<SObject>) result.get('records');

        System.assertEquals(1, records.size());

        System.assertEquals(
            achievement.Id,
            records[0].get('Id')
        );
    }

    @isTest
    static void testEmptyAchievements() {

        Consultant__c consultant = createConsultant();

        Test.startTest();

        Map<String, Object> result =
            AchievementTimelineController.getAchievements(
                consultant.Id,
                'Achievement_Header',
                'Achievement_Scores',
                'Achievement_Details',
                'DESC'
            );

        Test.stopTest();

        List<SObject> records =
            (List<SObject>) result.get('records');

        System.assertEquals(0, records.size());
    }

    @isTest
    static void testInvalidFieldSet() {

        Consultant__c consultant = createConsultant();

        Boolean exceptionThrown = false;

        Test.startTest();

        try {

            AchievementTimelineController.getAchievements(
                consultant.Id,
                'Invalid_Field_Set',
                'Achievement_Scores',
                'Achievement_Details',
                'DESC'
            );

        } catch (AuraHandledException e) {

            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(true, exceptionThrown);
    }

    @isTest
    static void testFieldSetPicklist() {

        AchievementFieldSetPicklist picklist =
            new AchievementFieldSetPicklist();

        Test.startTest();

        VisualEditor.DataRow defaultValue =
            picklist.getDefaultValue();

        VisualEditor.DynamicPickListRows values =
            picklist.getValues();

        Test.stopTest();

        System.assertNotEquals(null, defaultValue);
        System.assertNotEquals(null, values);
    }

    @isTest
static void testEmployerFeedback() {

    Talent_Review__c review =
        TalentReviewPDFControllerTest.createData();

    Id recordTypeId = Schema.SObjectType.Review_Feedback__c
        .getRecordTypeInfosByDeveloperName()
        .get('Employer_Feedback')
        .getRecordTypeId();

    Review_Feedback__c feedback = new Review_Feedback__c(
        Consultant__c = review.Consultant__c,
        RecordTypeId = recordTypeId,
        Date__c = Datetime.now(),
        Status__c = 'Submitted',
        Technical_Skill_Rating__c = 5,
        Communication_Rating__c = 4,
        Teamwork_Rating__c = 3,
        Client_Impact_Rating__c = 4
    );
    insert feedback;

    Achievement__c achievement = new Achievement__c(
        Consultant__c = review.Consultant__c,
        Feedback__c = feedback.Id,
        Date__c = Date.today(),
        Pillars__c = 'Technical Skill',
        Assessment__c = 'Exceeds Expectations',
        Details__c = 'Test Achievement'
    );
    insert achievement;

    Test.startTest();

    Map<String, Object> result =
        AchievementTimelineController.getTimeline(
            review.Id,
            'Review_Feedback__c',
            'Employer_Feedback',
            'Date__c',
            'Employer_Feedback_Header',
            'NONE',
            'Employer_Feedback_Comments',
            'DESC'
        );

    Test.stopTest();

    List<SObject> records =
        (List<SObject>) result.get('records');

    Map<Id, Integer> counts =
        (Map<Id, Integer>) result.get('achievementCounts');

    System.assertEquals(1, records.size());
    System.assertEquals(1, counts.get(feedback.Id));
    System.assertEquals(
        review.Consultant__c, result.get('consultantId')
    );
    System.assertEquals(
        4.00, records[0].get('Overall_Rating__c')
    );
}
@isTest
static void testSelfReview() {

    Talent_Review__c review =
        TalentReviewPDFControllerTest.createData();

    Id recordTypeId = Schema.SObjectType.Review_Feedback__c
        .getRecordTypeInfosByDeveloperName()
        .get('Self_Review')
        .getRecordTypeId();

    insert new Review_Feedback__c(
        Consultant__c = review.Consultant__c,
        RecordTypeId = recordTypeId,
        Date__c = Datetime.now(),
        Status__c = 'New'
    );

    Map<String, Object> result =
        AchievementTimelineController.getTimeline(
            review.Id,
            'Review_Feedback__c',
            'Self_Review',
            'Date__c',
            'NONE',
            'NONE',
            'Self_Review_Details',
            'DESC'
        );

    List<SObject> records =
        (List<SObject>) result.get('records');

    System.assertEquals(1, records.size());
}
@isTest
static void testInvalidConfiguration() {

    Talent_Review__c review =
        TalentReviewPDFControllerTest.createData();

    Boolean exceptionThrown = false;

    try {
        AchievementTimelineController.getTimeline(
            review.Id,
            'Account',
            '',
            'Date__c',
            'NONE',
            'NONE',
            'NONE',
            'DESC'
        );
    } catch (AuraHandledException e) {
        exceptionThrown = true;
    }

    System.assertEquals(true, exceptionThrown);

    exceptionThrown = false;

    try {
        AchievementTimelineController.getTimeline(
            review.Id,
            'Achievement__c',
            '',
            'Invalid_Field__c',
            'NONE',
            'NONE',
            'NONE',
            'DESC'
        );
    } catch (AuraHandledException e) {
        exceptionThrown = true;
    }

    System.assertEquals(true, exceptionThrown);
}
}