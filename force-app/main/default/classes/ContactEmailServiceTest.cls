@isTest
public class ContactEmailServiceTest {

    @isTest
    static void testPrimaryEmail() {  //created a acc then created a contact for that acc then checked if the created acc have the same primary email as the contact's.

        Account acc = new Account(Name = 'Test Employer');
        insert acc;

        Contact con = new Contact(
            LastName = 'John',
            AccountId = acc.Id,
            Email = 'john@gmail.com',
            Is_Primary__c = true
        );

        Test.startTest();
        insert con;
        Test.stopTest();

        Account updatedAcc = [
            SELECT Primary_Contact_Email__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            con.Email,
            updatedAcc.Primary_Contact_Email__c,
            'Primary contact email should match.'
        );
    }

    @isTest
    static void testEmailUpdate() {  //in this we are checking if the update email in contact is also auto updated in acc.

        Account acc = new Account(Name = 'Test Employer');
        insert acc;

        Contact con = new Contact(
            LastName = 'John',
            AccountId = acc.Id,
            Email = 'john@gmail.com',
            Is_Primary__c = true
        );
        insert con;

        Test.startTest();
        con.Email = 'newjohn@gmail.com';
        update con;
        Test.stopTest();

        Account updatedAcc = [
            SELECT Primary_Contact_Email__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            con.Email,
            updatedAcc.Primary_Contact_Email__c,
            'Primary contact email should be updated.'
        );
    }

    @isTest
    static void testRemovePrimary() {  //

        Account acc = new Account(Name = 'Test Employer');
        insert acc;

        Contact con = new Contact(
            LastName = 'John',
            AccountId = acc.Id,
            Email = 'john@gmail.com',
            Is_Primary__c = true
        );
        insert con;

        Test.startTest();
        con.Is_Primary__c = false;
        update con;
        Test.stopTest();

        Account updatedAcc = [
            SELECT Primary_Contact_Email__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            null,
            updatedAcc.Primary_Contact_Email__c,
            'Primary contact email should be empty.'
        );
    }
}