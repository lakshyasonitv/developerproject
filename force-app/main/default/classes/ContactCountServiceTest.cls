@isTest
public class ContactCountServiceTest {

    @isTest
    static void testContactInsert() {

        Account acc = new Account(Name = 'Test Employer');
        insert acc;

        Contact con = new Contact(
            LastName = 'John',
            AccountId = acc.Id
        );

        Test.startTest();
        insert con;
        Test.stopTest();

        acc = [
            SELECT Contact_Count__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            1, acc.Contact_Count__c,
            'Contact count should be 1.'
        );
    }

    @isTest
    static void testContactDelete() {

        Account acc = new Account(Name = 'Test Employer');
        insert acc;

        Contact con = new Contact(
            LastName = 'John',
            AccountId = acc.Id
        );
        insert con;

        Test.startTest();
        delete con;
        Test.stopTest();

        acc = [
            SELECT Contact_Count__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            0, acc.Contact_Count__c,
            'Contact count should be 0.'
        );
    }

    @isTest
    static void testContactUndelete() {

        Account acc = new Account(Name = 'Test Employer');
        insert acc;

        Contact con = new Contact(
            LastName = 'John',
            AccountId = acc.Id
        );
        insert con;
        delete con;

        Test.startTest();
        undelete con;
        Test.stopTest();

        acc = [
            SELECT Contact_Count__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            1, acc.Contact_Count__c,
            'Contact count should be restored to 1.'
        );
    }

    @isTest
    static void testContactTransfer() {

        Account acc1 = new Account(Name = 'Employer 1');
        Account acc2 = new Account(Name = 'Employer 2');

        insert new List<Account>{acc1, acc2};

        Contact con = new Contact(
            LastName = 'John',
            AccountId = acc1.Id
        );
        insert con;

        Test.startTest();
        con.AccountId = acc2.Id;
        update con;
        Test.stopTest();

        acc1 = [
            SELECT Contact_Count__c
            FROM Account WHERE Id = :acc1.Id
        ];

        acc2 = [
            SELECT Contact_Count__c
            FROM Account WHERE Id = :acc2.Id
        ];

        System.assertEquals(
            0, acc1.Contact_Count__c,
            'Old Account count should be 0.'
        );

        System.assertEquals(
            1, acc2.Contact_Count__c,
            'New Account count should be 1.'
        );
    }

    @isTest
    static void testBulkContacts() {

        Account acc = new Account(Name = 'Test Employer');
        insert acc;

        List<Contact> contacts = new List<Contact>();

        for (Integer i = 0; i < 200; i++) {
            contacts.add(new Contact(
                LastName = 'Contact ' + i,
                AccountId = acc.Id
            ));
        }

        Test.startTest();
        insert contacts;
        Test.stopTest();

        acc = [
            SELECT Contact_Count__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            200, acc.Contact_Count__c,
            'Contact count should be 200.'
        );
    }
}