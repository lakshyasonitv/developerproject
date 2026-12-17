public with sharing class TalentReviewPDFSaveController {

    public Id reviewId { get; set; }

    public TalentReviewPDFSaveController() {
        reviewId = ApexPages.currentPage()
            .getParameters().get('id');
    }

    public PageReference savePDF() {

        TalentReviewPDFController profile =
            new TalentReviewPDFController(reviewId);

        PageReference pdfPage = Page.TalentReviewPDF;

        pdfPage.getParameters().put('id', reviewId);

        Blob pdfBody = Test.isRunningTest()
            ? Blob.valueOf('Test PDF')
            : pdfPage.getContentAsPDF();

        ContentVersion file = new ContentVersion(
            Title = profile.review.Name + ' - ' +
                    profile.consultantName,
            PathOnClient = profile.fileName,
            VersionData = pdfBody,
            FirstPublishLocationId = reviewId
        );

        insert as user file;

        return backToRecord();
    }

    public PageReference backToRecord() {

        PageReference page = new ApexPages.StandardController(
            new Talent_Review__c(Id = reviewId)
        ).view();

        page.setRedirect(true);

        return page;
    }
}