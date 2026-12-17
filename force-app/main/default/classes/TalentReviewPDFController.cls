public with sharing class TalentReviewPDFController {

    public Talent_Review__c review { get; private set; }
    public Consultant__c consultant { get; private set; }
    public List<Achievement__c> achievements { get; private set; }
    public List<YearlyRating> yearlyRatings { get; private set; }
    public String consultantName { get; private set; }
    public String fileName { get; private set; }

    public TalentReviewPDFController() {

    this(ApexPages.currentPage().getParameters().get('id'));

    ApexPages.currentPage().getHeaders().put(
        'Content-Disposition',
        'attachment; filename="' + fileName + '"'
    );
}

public TalentReviewPDFController(Id reviewId) {

        review = [
            SELECT Id, Name, Consultant__c, Review_Year__c,
                   City__c, State__c, Country__c
            FROM Talent_Review__c
            WHERE Id = :reviewId
            WITH USER_MODE
        ];

        consultant = [
            SELECT Id, First_Name__c, Last_Name__c,
                   Years_of_Experience__c, Certifications__c,
                   Placements__c, Feedback_Count__c,
                   Average_Rating__c
            FROM Consultant__c
            WHERE Id = :review.Consultant__c
            WITH USER_MODE
        ];

        consultantName = consultant.First_Name__c + ' ' +
                         consultant.Last_Name__c;

        fileName = review.Name + ' - ' + consultantName + '.pdf';

        achievements = [
            SELECT Id, Name, Date__c, Pillars__c,
                   Assessment__c, Details__c, Note__c
            FROM Achievement__c
            WHERE Consultant__c = :consultant.Id
            WITH USER_MODE
            ORDER BY Date__c DESC NULLS LAST
        ];

        yearlyRatings = new List<YearlyRating>();

        for (AggregateResult result : [
            SELECT CALENDAR_YEAR(Date__c) reviewYear,
                   AVG(Technical_Skill_Rating__c) technical,
                   AVG(Communication_Rating__c) communication,
                   AVG(Teamwork_Rating__c) teamwork,
                   AVG(Client_Impact_Rating__c) clientImpact,
                   AVG(Overall_Rating__c) overall
            FROM Review_Feedback__c
            WHERE Consultant__c = :consultant.Id
            AND RecordType.DeveloperName = 'Employer_Feedback'
            AND Date__c != NULL
            WITH USER_MODE
            GROUP BY CALENDAR_YEAR(Date__c)
            ORDER BY CALENDAR_YEAR(Date__c) DESC
        ]) {
            yearlyRatings.add(new YearlyRating(result));
        }
    }

    public class YearlyRating {

        public Integer year { get; private set; }
        public Decimal technical { get; private set; }
        public Decimal communication { get; private set; }
        public Decimal teamwork { get; private set; }
        public Decimal clientImpact { get; private set; }
        public Decimal overall { get; private set; }

        public YearlyRating(AggregateResult result) {

            year = (Integer) result.get('reviewYear');
            technical = roundRating(result.get('technical'));
            communication = roundRating(result.get('communication'));
            teamwork = roundRating(result.get('teamwork'));
            clientImpact = roundRating(result.get('clientImpact'));
            overall = roundRating(result.get('overall'));
        }
    }

    private static Decimal roundRating(Object value) {

        return value == null
            ? null
            : ((Decimal) value).setScale(2);
    }
}