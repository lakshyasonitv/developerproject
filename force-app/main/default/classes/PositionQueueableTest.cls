@isTest
private class PositionQueueableTest {

    private static Position__c createPosition(Integer openings) {

        Account employer = new Account(
            Name = 'Queueable Test Employer'
        );
        insert employer;

        Position__c position = new Position__c(
            Name = 'Queueable Test Position',
            Employer__c = employer.Id,
            Openings__c = openings,
            Status__c = 'Open',
            Hourly_Rate__c = 1000
        );

        insert position;

        return position;
    }

    private static Consultant__c createConsultant() {

        Consultant__c consultant = new Consultant__c(
            First_Name__c = 'Test',
            Last_Name__c = 'Consultant',
            Email__c = 'queueable@example.com',
            DOB__c = Date.newInstance(2000, 1, 1),
            Gender__c = 'Male',
            Education__c = 'BTech'
        );

        insert consultant;

        return consultant;
    }

    @isTest
    static void testSingleHiring() {

        Position__c position = createPosition(3);
        Consultant__c consultant = createConsultant();

        Test.startTest();

        insert new Hiring__c(
            Consultant__c = consultant.Id,
            Employer__c = position.Employer__c,
            Position__c = position.Id,
            Hire_Date__c = Date.today()
        );

        Test.stopTest();

        position = [
            SELECT Openings__c, Status__c
            FROM Position__c
            WHERE Id = :position.Id
        ];

        System.assertEquals(
            2, position.Openings__c,
            'One hiring should reduce openings by one.'
        );

        System.assertEquals(
            'Open', position.Status__c,
            'Position should remain open.'
        );
    }

    @isTest
    static void testMultipleHirings() {

        Position__c position = createPosition(5);
        Consultant__c consultant = createConsultant();

        List<Hiring__c> hirings = new List<Hiring__c>();

        for (Integer i = 0; i < 3; i++) {

            hirings.add(new Hiring__c(
                Consultant__c = consultant.Id,
                Employer__c = position.Employer__c,
                Position__c = position.Id,
                Hire_Date__c = Date.today()
            ));
        }

        Test.startTest();

        insert hirings;

        Test.stopTest();

        position = [
            SELECT Openings__c, Status__c
            FROM Position__c
            WHERE Id = :position.Id
        ];

        System.assertEquals(
            2, position.Openings__c,
            'Three hirings should reduce openings by three.'
        );

        System.assertEquals(
            'Open', position.Status__c,
            'Position should remain open.'
        );
    }

    @isTest
    static void testQueueableChaining() {

        Position__c position = createPosition(1);

        Map<Id, Integer> hiringCounts =
            new Map<Id, Integer>{
                position.Id => 1
            };

        AsyncOptions options = new AsyncOptions();
        options.MaximumQueueableStackDepth = 2;

        Test.startTest();

        System.enqueueJob(
            new ReduceOpeningsQueueable(hiringCounts),
            options
        );

        Test.stopTest();

        position = [
            SELECT Openings__c, Status__c
            FROM Position__c
            WHERE Id = :position.Id
        ];

        System.assertEquals(
            0, position.Openings__c,
            'Openings should become zero.'
        );

        System.assertEquals(
            'Filled', position.Status__c,
            'Second Queueable should mark position as Filled.'
        );
    }

    @isTest
    static void testFillPositionsQueueable() {

        Position__c position = createPosition(0);

        Test.startTest();

        System.enqueueJob(
            new FillPositionsQueueable(
                new Set<Id>{position.Id}
            )
        );

        Test.stopTest();

        position = [
            SELECT Status__c
            FROM Position__c
            WHERE Id = :position.Id
        ];

        System.assertEquals(
            'Filled', position.Status__c,
            'Position with zero openings should become Filled.'
        );
    }

    @isTest
    static void testPositionWithAvailableOpenings() {

        Position__c position = createPosition(3);

        Test.startTest();

        System.enqueueJob(
            new FillPositionsQueueable(
                new Set<Id>{position.Id}
            )
        );

        Test.stopTest();

        position = [
            SELECT Status__c
            FROM Position__c
            WHERE Id = :position.Id
        ];

        System.assertEquals(
            'Open', position.Status__c,
            'Position with available openings should remain Open.'
        );
    }

    @isTest
    static void testHiringWithoutPosition() {

        Position__c position = createPosition(3);
        Consultant__c consultant = createConsultant();

        Test.startTest();

        insert new Hiring__c(
            Consultant__c = consultant.Id,
            Employer__c = position.Employer__c,
            Hire_Date__c = Date.today()
        );

        System.assertEquals(
            0, Limits.getQueueableJobs(),
            'Hiring without position should not enqueue a job.'
        );

        Test.stopTest();

        position = [
            SELECT Openings__c
            FROM Position__c
            WHERE Id = :position.Id
        ];

        System.assertEquals(
            3, position.Openings__c,
            'Unrelated position openings should remain unchanged.'
        );
    }

    @isTest
    static void testBulkHirings() {

        Position__c position = createPosition(250);
        Consultant__c consultant = createConsultant();

        List<Hiring__c> hirings = new List<Hiring__c>();

        for (Integer i = 0; i < 200; i++) {

            hirings.add(new Hiring__c(
                Consultant__c = consultant.Id,
                Employer__c = position.Employer__c,
                Position__c = position.Id,
                Hire_Date__c = Date.today()
            ));
        }

        Test.startTest();

        insert hirings;

        System.assertEquals(
            1, Limits.getQueueableJobs(),
            '200 hirings should enqueue only one job.'
        );

        Test.stopTest();

        position = [
            SELECT Openings__c, Status__c, Employer__c
            FROM Position__c
            WHERE Id = :position.Id
        ];

        System.assertEquals(
            50, position.Openings__c,
            '200 hirings should reduce openings from 250 to 50.'
        );

        System.assertEquals(
            'Open', position.Status__c,
            'Position should remain Open.'
        );

        Account employer = [
            SELECT Open_Positions__c
            FROM Account
            WHERE Id = :position.Employer__c
        ];

        System.assertEquals(
            50, employer.Open_Positions__c,
            'Employer roll-up should update automatically.'
        );
    }
}