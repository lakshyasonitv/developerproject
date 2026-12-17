@isTest
public class TalentReviewPDFSaveControllerTest {

    @isTest
    static void testSavePDF() {

        Talent_Review__c review =
            TalentReviewPDFControllerTest.createData();

        Test.setCurrentPage(Page.TalentReviewPDFSave);

        ApexPages.currentPage().getParameters().put(
            'id', review.Id
        );

        TalentReviewPDFSaveController controller =
            new TalentReviewPDFSaveController();

        Test.startTest();

        PageReference result = controller.savePDF();

        Test.stopTest();

        ContentDocumentLink fileLink = [
            SELECT ContentDocumentId
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :review.Id
            LIMIT 1
        ];

        ContentVersion file = [
            SELECT Title, PathOnClient, FileExtension
            FROM ContentVersion
            WHERE ContentDocumentId = :fileLink.ContentDocumentId
            AND IsLatest = true
            LIMIT 1
        ];

        System.assertEquals('pdf', file.FileExtension);

        System.assert(
            file.PathOnClient.endsWith('Test Consultant.pdf')
        );

        System.assertNotEquals(null, result);
        System.assertEquals(true, result.getRedirect());
    }

    @isTest
    static void testCancel() {

        Talent_Review__c review =
            TalentReviewPDFControllerTest.createData();

        Test.setCurrentPage(Page.TalentReviewPDFSave);

        ApexPages.currentPage().getParameters().put(
            'id', review.Id
        );

        TalentReviewPDFSaveController controller =
            new TalentReviewPDFSaveController();

        PageReference result = controller.backToRecord();

        System.assertNotEquals(null, result);
        System.assertEquals(true, result.getRedirect());

        Integer fileCount = [
            SELECT COUNT()
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :review.Id
        ];

        System.assertEquals(0, fileCount);
    }
}