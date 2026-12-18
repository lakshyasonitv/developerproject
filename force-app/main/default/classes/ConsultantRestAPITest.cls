@IsTest
private class ConsultantRestAPITest {

    // Prepare a REST request
    private static void setupRequest(String method) {
        RestContext.request = new RestRequest();
        RestContext.response = new RestResponse();

        RestContext.request.requestURI =
            '/services/apexrest/consultants/';

        RestContext.request.httpMethod = method;
    }

    // Create test consultant using POST
    private static void createTestConsultant(String email) {

        setupRequest('POST');

        Consultant__c consultant = new Consultant__c(
            First_Name__c = 'Rohan',
            Last_Name__c = 'Gupta',
            Email__c = email,
            DOB__c = Date.newInstance(2001, 5, 15),
            Gender__c = 'Male',
            Education__c = 'MCA',
            Married__c = false
        );

        RestContext.request.requestBody =
            Blob.valueOf(JSON.serialize(consultant));

        ConsultantRestAPI.createConsultant();
    }

    @IsTest
    static void testGetConsultant() {

        createTestConsultant('get@example.com');
        System.assertEquals(201, RestContext.response.statusCode);

        setupRequest('GET');

        RestContext.request.addParameter(
            'email', 'get@example.com'
        );

        ConsultantRestAPI.getConsultant();

        System.assertEquals(200, RestContext.response.statusCode);
        System.assert(
            RestContext.response.responseBody.toString()
                .contains('get@example.com')
        );
    }

    @IsTest
    static void testMissingEmail() {

        setupRequest('GET');

        ConsultantRestAPI.getConsultant();

        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void testConsultantNotFound() {

        setupRequest('GET');

        RestContext.request.addParameter(
            'email', 'notfound@example.com'
        );

        ConsultantRestAPI.getConsultant();

        System.assertEquals(404, RestContext.response.statusCode);
    }

    @IsTest
    static void testCreateConsultant() {

        createTestConsultant('create@example.com');

        System.assertEquals(201, RestContext.response.statusCode);

        Integer total = [
            SELECT COUNT()
            FROM Consultant__c
            WHERE Email__c = 'create@example.com'
        ];

        System.assertEquals(1, total);
    }

    @IsTest
    static void testMissingRequiredFields() {

        setupRequest('POST');

        RestContext.request.requestBody =
            Blob.valueOf('{"First_Name__c":"Rohan"}');

        ConsultantRestAPI.createConsultant();

        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void testDuplicateEmail() {

        createTestConsultant('duplicate@example.com');
        System.assertEquals(201, RestContext.response.statusCode);

        createTestConsultant('duplicate@example.com');

        System.assertEquals(409, RestContext.response.statusCode);
    }

    @IsTest
    static void testInvalidJSON() {

        setupRequest('POST');

        RestContext.request.requestBody =
            Blob.valueOf('invalid json');

        ConsultantRestAPI.createConsultant();

        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void testInvalidDOB() {

        setupRequest('POST');

        Consultant__c consultant = new Consultant__c(
            First_Name__c = 'Rohan',
            Last_Name__c = 'Gupta',
            Email__c = 'invaliddob@example.com',
            DOB__c = Date.today().addDays(1),
            Gender__c = 'Male',
            Education__c = 'MCA'
        );

        RestContext.request.requestBody =
            Blob.valueOf(JSON.serialize(consultant));

        ConsultantRestAPI.createConsultant();

        System.assertEquals(400, RestContext.response.statusCode);
    }
}