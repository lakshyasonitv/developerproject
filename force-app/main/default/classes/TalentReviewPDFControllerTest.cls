@isTest
public class TalentReviewPDFControllerTest {

    public static Talent_Review__c createData() {

        Account employer = new Account(
            Name = 'Test Employer'
        );
        insert employer;

        Consultant__c consultant = new Consultant__c(
            First_Name__c = 'Test',
            Last_Name__c = 'Consultant',
            Email__c = 'testconsultant@example.com',
            DOB__c = Date.newInstance(2000, 1, 1),
            Gender__c = 'Male',
            Education__c = 'BTech',
            Years_of_Experience__c = 5,
            Certifications__c = 3
        );
        insert consultant;

        Talent_Review__c review = new Talent_Review__c(
            Consultant__c = consultant.Id,
            Employer__c = employer.Id,
            Review_Year__c = 2026,
            Status__c = 'Active'
        );
        insert review;

        return review;
    }

    @isTest
    static void testPDFController() {

        Talent_Review__c review = createData();

        Id recordTypeId = Schema.SObjectType.Review_Feedback__c
            .getRecordTypeInfosByDeveloperName()
            .get('Employer_Feedback')
            .getRecordTypeId();

        Review_Feedback__c feedback = new Review_Feedback__c(
            Consultant__c = review.Consultant__c,
            RecordTypeId = recordTypeId,
            Date__c = Datetime.newInstance(2026, 1, 10, 12, 0, 0),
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
            Date__c = Date.newInstance(2026, 2, 10),
            Pillars__c = 'Technical Skill',
            Assessment__c = 'Exceeds Expectations',
            Details__c = 'Test Achievement'
        );
        insert achievement;

        Test.startTest();

        TalentReviewPDFController controller =
            new TalentReviewPDFController(review.Id);

        Test.stopTest();

        System.assertEquals(
            'Test Consultant', controller.consultantName
        );

        System.assertEquals(1, controller.achievements.size());
        System.assertEquals(1, controller.yearlyRatings.size());

        System.assertEquals(
            4.00, controller.yearlyRatings[0].overall
        );

        System.assertEquals(
            2026, controller.yearlyRatings[0].year
        );

        System.assertEquals(
            controller.review.Name + ' - Test Consultant.pdf',
            controller.fileName
        );
    }

    @isTest
    static void testEmptyRecords() {

        Talent_Review__c review = createData();

        TalentReviewPDFController controller =
            new TalentReviewPDFController(review.Id);

        System.assertEquals(0, controller.achievements.size());
        System.assertEquals(0, controller.yearlyRatings.size());
    }

    @isTest
    static void testVisualforceConstructor() {

        Talent_Review__c review = createData();

        Test.setCurrentPage(Page.TalentReviewPDF);

        ApexPages.currentPage().getParameters().put(
            'id', review.Id
        );

        TalentReviewPDFController controller =
            new TalentReviewPDFController();

        System.assertEquals(review.Id, controller.review.Id);

        System.assertNotEquals(
            null,
            ApexPages.currentPage().getHeaders()
                .get('Content-Disposition')
        );
    }
}