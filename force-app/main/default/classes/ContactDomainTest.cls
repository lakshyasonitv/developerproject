@isTest
public class ContactDomainTest {

    @testSetup
    static void setupData() {
        Account acc = new Account(Name = 'Test Employer');
        insert acc;

        Contact con = new Contact(
            LastName = 'John',
            AccountId = acc.Id,
            Is_Primary__c = true
        );
        insert con;
    }

    @isTest   //deliberately trying to insert a second primary contact. Our trigger should prevent this insertion.
    static void testDuplicatePrimaryContact() {

        Account acc = [SELECT Id FROM Account LIMIT 1];

        Contact con = new Contact(
            LastName = 'Rahul',
            AccountId = acc.Id,
            Is_Primary__c = true
        );

        Test.startTest();
        Database.SaveResult result = Database.insert(con, false);
        Test.stopTest();

        System.assertEquals(
            false, result.isSuccess(),
            'Duplicate primary contact should not be allowed.'
        );
    }

    @isTest  //deliberately trying to insert a non-primary contact. Our trigger should allow this insertion.
    static void testNonPrimaryContact() {

        Account acc = [SELECT Id FROM Account LIMIT 1];

        Contact con = new Contact(
            LastName = 'Amit',
            AccountId = acc.Id,
            Is_Primary__c = false
        );

        Test.startTest();
        Database.SaveResult result = Database.insert(con, false);
        Test.stopTest();

        System.assertEquals(
            true, result.isSuccess(),
            'Non-primary contact should be allowed.'
        );
    }
}