Talent_Review__c review = [
    SELECT Id, Name
    FROM Talent_Review__c
    WHERE Consultant__r.Name = 'CON-0000'
    ORDER BY Review_Year__c DESC
    LIMIT 1
];

System.debug('Review Name: ' + review.Name);

System.debug(
    URL.getOrgDomainUrl().toExternalForm() +
    '/apex/TalentReviewPDF?id=' + review.Id
);