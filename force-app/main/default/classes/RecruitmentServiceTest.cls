@IsTest
private class RecruitmentServiceTest {

    // Helper method to create an employer
    private static Account createEmployer(String employerName) {

        Account employer = new Account(
            Name = employerName
        );

        insert as system employer;

        return employer;
    }


    // Helper method to create a consultant
    private static Consultant__c createConsultant(String email) {

        Consultant__c consultant = new Consultant__c(
            First_Name__c = 'John',
            Last_Name__c = 'Sharma',
            Email__c = email,
            DOB__c = Date.today().addYears(-25)
        );

        insert as system consultant;

        return consultant;
    }


    // Helper method to create a hiring record
    private static Hiring__c createHiring(
        Id employerId, Id consultantId
    ) {

        Hiring__c hiring = new Hiring__c(
            Employer__c = employerId,
            Consultant__c = consultantId,
            Hire_Date__c = Date.today()
        );

        insert as system hiring;

        return hiring;
    }


    // TEST 1: Get consultant names
    @IsTest
    static void testGetConsultantNames() {

        Account employer = createEmployer('Employer 1');

        Consultant__c consultant =
            createConsultant('john@example.com');

        createHiring(employer.Id, consultant.Id);

        consultant = [
            SELECT Name FROM Consultant__c
            WHERE Id = :consultant.Id
            WITH SYSTEM_MODE
        ];

        Test.startTest();

        List<String> names =
            RecruitmentService.getConsultantNames(employer.Id);

        Test.stopTest();

        System.assertEquals(1, names.size(),
            'Expected one consultant');

        System.assertEquals(consultant.Name, names[0],
            'Consultant name should match');
    }


    // TEST 2: Employer without consultants
    @IsTest
    static void testEmployerWithoutConsultants() {

        Account employer = createEmployer('Empty Employer');

        List<String> names =
            RecruitmentService.getConsultantNames(employer.Id);

        System.assertEquals(0, names.size(),
            'Expected an empty list');
    }


    // TEST 3: Null employer ID
    @IsTest
    static void testInvalidEmployer() {

        try {
            RecruitmentService.getConsultantNames(null);

            System.assert(false, 'Expected an exception');

        } catch (RecruitmentService.InvalidEmployerException e) {

            System.assertEquals(
                'Invalid employer ID.',
                e.getMessage(),
                'Incorrect exception message'
            );
        }
    }


    // TEST 4: Incorrect object ID
    @IsTest
    static void testWrongObjectId() {

        // User ID is not an Account ID
        Id wrongId = UserInfo.getUserId();

        try {
            RecruitmentService.getConsultantNames(wrongId);

            System.assert(false, 'Expected an exception');

        } catch (RecruitmentService.InvalidEmployerException e) {

            System.assertEquals(
                'Invalid employer ID.',
                e.getMessage(),
                'Wrong object ID should be rejected'
            );
        }
    }


    // TEST 5: Get consultants for all employers
    @IsTest
    static void testGetConsultantsByEmployer() {

        Account employer1 = createEmployer('Employer 1');
        Account employer2 = createEmployer('Employer 2');

        Consultant__c consultant1 =
            createConsultant('john1@example.com');

        Consultant__c consultant2 =
            createConsultant('john2@example.com');

        createHiring(employer1.Id, consultant1.Id);
        createHiring(employer1.Id, consultant2.Id);
        createHiring(employer2.Id, consultant1.Id);

        Test.startTest();

        Map<Id, Set<Id>> result =
            RecruitmentService.getConsultantsByEmployer();

        Test.stopTest();

        System.assertEquals(2, result.size(),
            'Expected two employers');

        System.assertEquals(2, result.get(employer1.Id).size(),
            'Employer 1 should have two consultants');

        System.assertEquals(1, result.get(employer2.Id).size(),
            'Employer 2 should have one consultant');

        System.assert(result.get(employer1.Id).contains(consultant1.Id),
            'Consultant 1 should belong to employer 1');

        System.assert(result.get(employer2.Id).contains(consultant1.Id),
            'Consultant 1 should belong to employer 2');
    }


    // TEST 6: Get consultants for selected employers
    @IsTest
    static void testSelectedEmployers() {

        Account employer1 = createEmployer('Employer 1');
        Account employer2 = createEmployer('Employer 2');

        Consultant__c consultant =
            createConsultant('john@example.com');

        createHiring(employer1.Id, consultant.Id);
        createHiring(employer2.Id, consultant.Id);

        Set<Id> employerIds = new Set<Id>();
        employerIds.add(employer1.Id);

        Test.startTest();

        Map<Id, Set<Id>> result =
            RecruitmentService.getConsultantsByEmployer(employerIds);

        Test.stopTest();

        System.assertEquals(1, result.size(),
            'Only one employer should be returned');

        System.assert(result.containsKey(employer1.Id),
            'Employer 1 should exist');

        System.assert(!result.containsKey(employer2.Id),
            'Employer 2 should not exist');

        System.assert(result.get(employer1.Id).contains(consultant.Id),
            'Expected consultant is missing');
    }


    // TEST 7: Empty employer set
    @IsTest
    static void testEmptyEmployerSet() {

        Set<Id> employerIds = new Set<Id>();

        Map<Id, Set<Id>> result =
            RecruitmentService.getConsultantsByEmployer(employerIds);

        System.assertEquals(0, result.size(),
            'Expected an empty map');
    }


    // TEST 8: Duplicate consultant prevention
    @IsTest
    static void testDuplicateConsultants() {

        Account employer = createEmployer('Employer 1');

        Consultant__c consultant =
            createConsultant('john@example.com');

        Hiring__c hiring = new Hiring__c(
            Employer__c = employer.Id,
            Consultant__c = consultant.Id
        );

        List<Hiring__c> hiringRecords = new List<Hiring__c>();

        // Add the same hiring twice
        hiringRecords.add(hiring);
        hiringRecords.add(hiring);

        Map<Id, Set<Id>> result =
            RecruitmentService.groupConsultants(hiringRecords);

        System.assertEquals(1, result.get(employer.Id).size(),
            'Duplicate consultants should not be included');
    }


    // TEST 9: Normal working days
    @IsTest
    static void testCountWorkingDays() {

        Date startDate = Date.newInstance(2026, 12, 1);
        Date endDate = Date.newInstance(2026, 12, 10);

        System.assertEquals(6,
            RecruitmentService.countWorkingDays(startDate, endDate),
            'Expected six working days');
    }


    // TEST 10: Reversed dates
    @IsTest
    static void testReversedDates() {

        Date startDate = Date.newInstance(2026, 12, 10);
        Date endDate = Date.newInstance(2026, 12, 1);

        System.assertEquals(6,
            RecruitmentService.countWorkingDays(startDate, endDate),
            'Reversed dates should produce the same result');
    }


    // TEST 11: Identical dates
    @IsTest
    static void testSameDates() {

        Date currentDate = Date.newInstance(2026, 12, 1);

        System.assertEquals(0,
            RecruitmentService.countWorkingDays(
                currentDate, currentDate
            ),
            'Identical dates should return zero');
    }


    // TEST 12: Consecutive dates
    @IsTest
    static void testConsecutiveDates() {

        Date startDate = Date.newInstance(2026, 12, 1);
        Date endDate = startDate.addDays(1);

        System.assertEquals(0,
            RecruitmentService.countWorkingDays(startDate, endDate),
            'Consecutive dates should return zero');
    }


    // TEST 13: Weekend exclusion
    @IsTest
    static void testWeekendDays() {

        // Friday
        Date startDate = Date.newInstance(2026, 12, 4);

        // Monday
        Date endDate = Date.newInstance(2026, 12, 7);

        System.assertEquals(0,
            RecruitmentService.countWorkingDays(startDate, endDate),
            'Saturday and Sunday should not be counted');
    }


    // TEST 14: Null dates
    @IsTest
    static void testInvalidDates() {

        try {
            RecruitmentService.countWorkingDays(null, Date.today());

            System.assert(false, 'Expected an exception');

        } catch (IllegalArgumentException e) {

            System.assertEquals(
                'Dates cannot be null.',
                e.getMessage(),
                'Incorrect exception message'
            );
        }

        try {
            RecruitmentService.countWorkingDays(Date.today(), null);

            System.assert(false, 'Expected an exception');

        } catch (IllegalArgumentException e) {

            System.assertEquals(
                'Dates cannot be null.',
                e.getMessage(),
                'Null end date should be rejected'
            );
        }
    }


    // TEST 15: Large date range (approximately 10 years)
    @IsTest
    static void testLargeDateRange() {

        Date startDate = Date.newInstance(2020, 1, 1);
        Date endDate = startDate.addDays(3641);

        // 3640 days between endpoints = 520 complete weeks
        // 520 weeks * 5 working days = 2600

        System.assertEquals(2600,
            RecruitmentService.countWorkingDays(startDate, endDate),
            'Incorrect working days for a large date range');
    }


    // TEST 16: List objects and caching
    @IsTest
    static void testListOrgObjects() {

        Test.startTest();

        Map<String, List<String>> result =
            RecruitmentService.listOrgObjects();

        Map<String, List<String>> cachedResult =
            RecruitmentService.listOrgObjects();

        Test.stopTest();

        System.assert(result.containsKey('Standard'),
            'Standard category is missing');

        System.assert(result.containsKey('Custom'),
            'Custom category is missing');

        System.assertEquals(result, cachedResult,
            'Cached result should match the original result');

        // Verify sorting
        List<String> standardCopy = result.get('Standard').clone();
        standardCopy.sort();

        List<String> customCopy = result.get('Custom').clone();
        customCopy.sort();

        System.assertEquals(standardCopy, result.get('Standard'),
            'Standard objects should be sorted');

        System.assertEquals(customCopy, result.get('Custom'),
            'Custom objects should be sorted');

        // Verify standard and custom classification
        Map<String, Schema.SObjectType> allObjects =
            Schema.getGlobalDescribe();

        for (String objectName : result.get('Standard')) {

            System.assertEquals(false,
                allObjects.get(objectName).getDescribe().isCustom(),
                'Standard list contains a custom object');
        }

        for (String objectName : result.get('Custom')) {

            System.assertEquals(true,
                allObjects.get(objectName).getDescribe().isCustom(),
                'Custom list contains a standard object');
        }

        System.assertEquals(
            allObjects.size(),
            result.get('Standard').size() + result.get('Custom').size(),
            'All objects should be included'
        );
    }


    // TEST 17: Bulk testing with 200 records
    @IsTest
    static void testBulkConsultants() {

        Account employer = createEmployer('Bulk Employer');

        List<Consultant__c> consultants =
            new List<Consultant__c>();

        // Create 200 consultants
        for (Integer i = 0; i < 200; i++) {

            Consultant__c consultant = new Consultant__c(
                First_Name__c = 'John',
                Last_Name__c = 'Consultant ' + i,
                Email__c = 'consultant' + i + '@example.com',
                DOB__c = Date.today().addYears(-25)
            );

            consultants.add(consultant);
        }

        insert as system consultants;

        // Create 200 hiring records
        List<Hiring__c> hirings = new List<Hiring__c>();

        for (Consultant__c consultant : consultants) {

            Hiring__c hiring = new Hiring__c(
                Employer__c = employer.Id,
                Consultant__c = consultant.Id,
                Hire_Date__c = Date.today()
            );

            hirings.add(hiring);
        }

        insert as system hirings;

        Test.startTest();

        Map<Id, Set<Id>> result =
            RecruitmentService.getConsultantsByEmployer();

        List<String> names =
            RecruitmentService.getConsultantNames(employer.Id);

        Map<Id, Set<Id>> filteredResult =
            RecruitmentService.getConsultantsByEmployer(
                new Set<Id>{employer.Id}
            );

        Test.stopTest();

        System.assertEquals(200, result.get(employer.Id).size(),
            'Expected 200 consultants in the map');

        System.assertEquals(200, names.size(),
            'Expected 200 consultant names');

        System.assertEquals(200, filteredResult.get(employer.Id).size(),
            'Expected 200 consultants in the filtered map');
    }
}