@isTest
private class PostalCodeServiceTest {

    // Simulates different API responses.
    private class PostalCodeMock implements HttpCalloutMock {

        private Integer statusCode;
        private String responseBody;
        private Boolean timeout;

        public PostalCodeMock(
            Integer statusCode,
            String responseBody,
            Boolean timeout
        ) {
            this.statusCode = statusCode;
            this.responseBody = responseBody;
            this.timeout = timeout;
        }

        public HttpResponse respond(HttpRequest request) {

            if (timeout) {
                throw new CalloutException('Read timed out');
            }

            HttpResponse response = new HttpResponse();

            response.setStatusCode(statusCode);
            response.setBody(responseBody);

            return response;
        }
    }

    // Reusable successful API response.
    private static String successResponse() {

        return '{"places":[{"place name":"Beverly Hills",'
            + '"state":"California"}]}';
    }

    // Creates an Employer with no initial postal code.
    private static Account createEmployer() {

        Account employer = new Account(
            Name = 'Postal Code Test Employer',
            BillingCountry = 'USA'
        );

        insert employer;

        return employer;
    }

    @isTest
    static void testSuccessfulLookup() {

        Account employer = createEmployer();

        Test.startTest();

        Test.setMock(
            HttpCalloutMock.class,
            new PostalCodeMock(200, successResponse(), false)
        );

        employer.BillingPostalCode = '90210';
        update employer;

        Test.stopTest();

        employer = [
            SELECT BillingCity, BillingState
            FROM Account
            WHERE Id = :employer.Id
        ];

        System.assertEquals(
            'Beverly Hills', employer.BillingCity,
            'Billing City should be populated.'
        );

        System.assertEquals(
            'California', employer.BillingState,
            'Billing State should be populated.'
        );

        Integer logCount = [
            SELECT COUNT()
            FROM Integration_Log__c
            WHERE Employer__c = :employer.Id
        ];

        System.assertEquals(
            0, logCount,
            'Successful lookup should not create an error log.'
        );
    }

    @isTest
    static void testServerError() {

        Account employer = createEmployer();

        Test.startTest();

        Test.setMock(
            HttpCalloutMock.class,
            new PostalCodeMock(500, '{}', false)
        );

        employer.BillingPostalCode = '90210';
        update employer;

        Test.stopTest();

        Integration_Log__c log = [
            SELECT Error_Type__c, Status_Code__c,
                   Error_Message__c, Postal_Code__c
            FROM Integration_Log__c
            WHERE Employer__c = :employer.Id
        ];

        System.assertEquals(
            'HTTP Error', log.Error_Type__c,
            'HTTP failure should be recorded.'
        );

        System.assertEquals(
            500, log.Status_Code__c,
            'HTTP status should be 500.'
        );

        System.assertEquals(
            '90210', log.Postal_Code__c,
            'Failed postal code should be recorded.'
        );

        employer = [
            SELECT BillingPostalCode, BillingCity
            FROM Account
            WHERE Id = :employer.Id
        ];

        System.assertEquals(
            '90210', employer.BillingPostalCode,
            'Employer should remain saved after API failure.'
        );

        System.assertEquals(
            null, employer.BillingCity,
            'Failed lookup should not populate the city.'
        );
    }

    @isTest
    static void testTimeout() {

        Account employer = createEmployer();

        Test.startTest();

        Test.setMock(
            HttpCalloutMock.class,
            new PostalCodeMock(0, '', true)
        );

        employer.BillingPostalCode = '90210';
        update employer;

        Test.stopTest();

        Integration_Log__c log = [
            SELECT Error_Type__c, Error_Message__c,
                   Status_Code__c
            FROM Integration_Log__c
            WHERE Employer__c = :employer.Id
        ];

        System.assertEquals(
            'Timeout', log.Error_Type__c,
            'Timeout should be recorded.'
        );

        System.assertEquals(
            null, log.Status_Code__c,
            'Timeout should not contain an HTTP status.'
        );

        employer = [
            SELECT BillingPostalCode
            FROM Account
            WHERE Id = :employer.Id
        ];

        System.assertEquals(
            '90210', employer.BillingPostalCode,
            'Employer should remain saved after timeout.'
        );
    }

    @isTest
    static void testInvalidResponse() {

        Test.startTest();

        Test.setMock(
            HttpCalloutMock.class,
            new PostalCodeMock(200, '{"places":[]}', false)
        );

        PostalCodeService.LookupResult result =
            PostalCodeService.lookup('90210', 'USA');

        Test.stopTest();

        System.assertEquals(
            false, result.success,
            'Empty places should not be successful.'
        );

        System.assertEquals(
            'Invalid Response', result.errorType,
            'Invalid response should be identified.'
        );
    }

    @isTest
    static void testUnsupportedCountry() {

        Test.startTest();

        PostalCodeService.LookupResult result =
            PostalCodeService.lookup('90210', 'Unknown Country');

        System.assertEquals(
            0, Limits.getCallouts(),
            'Unsupported country should not perform a callout.'
        );

        Test.stopTest();

        System.assertEquals(
            false, result.success,
            'Unsupported country should fail.'
        );

        System.assertEquals(
            'Unsupported Country', result.errorType,
            'Correct error type should be returned.'
        );
    }

    @isTest
    static void testCountryCodes() {

        System.assertEquals(
            'us', PostalCodeService.getCountryCode('USA'),
            'USA should map to us.'
        );

        System.assertEquals(
            'us', PostalCodeService.getCountryCode('US'),
            'US should map to us.'
        );

        System.assertEquals(
            'in', PostalCodeService.getCountryCode('India'),
            'India should map to in.'
        );

        System.assertEquals(
            'fr', PostalCodeService.getCountryCode('France'),
            'France should map to fr.'
        );

        System.assertEquals(
            null, PostalCodeService.getCountryCode(null),
            'Empty country should return null.'
        );
    }

    @isTest
    static void testUnchangedPostalCode() {

        Account employer = createEmployer();

        Test.startTest();

        Test.setMock(
            HttpCalloutMock.class,
            new PostalCodeMock(200, successResponse(), false)
        );

        employer.BillingPostalCode = '90210';
        update employer;

        Integer initialJobs = Limits.getQueueableJobs();

        employer.Name = 'Updated Employer Name';
        update employer;

        System.assertEquals(
            initialJobs, Limits.getQueueableJobs(),
            'Unrelated updates should not enqueue another job.'
        );

        Test.stopTest();
    }

    @isTest
    static void testBulkAccounts() {

        List<Account> employers = new List<Account>();

        for (Integer i = 0; i < 200; i++) {

            employers.add(new Account(
                Name = 'Bulk Postal Employer ' + i,
                BillingPostalCode = '90210',
                BillingCountry = 'USA'
            ));
        }

        Test.startTest();

        Test.setMock(
            HttpCalloutMock.class,
            new PostalCodeMock(200, successResponse(), false)
        );

        insert employers;

        System.assertEquals(
            1, Limits.getQueueableJobs(),
            'Bulk insert should enqueue one initial job.'
        );

        Test.stopTest();

        Set<Id> employerIds =
            new Map<Id, Account>(employers).keySet();

        Integer updatedCount = [
            SELECT COUNT()
            FROM Account
            WHERE Id IN :employerIds
            AND BillingCity = 'Beverly Hills'
            AND BillingState = 'California'
        ];

        System.assertEquals(
            200, updatedCount,
            'All 200 Employers should have updated addresses.'
        );
    }
}