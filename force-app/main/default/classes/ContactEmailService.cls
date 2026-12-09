public without sharing class ContactEmailService {

    public static void updatePrimaryEmail(
        List<Contact> newContacts,
        List<Contact> oldContacts
    ) {

        Set<Id> accIds = new Set<Id>();

        if (newContacts != null) {
            for (Contact con : newContacts) {
                if (con.Is_Primary__c) {
                    accIds.add(con.AccountId);
                }
            }
        }

        if (oldContacts != null) {
            for (Contact con : oldContacts) {
                if (con.Is_Primary__c) {
                    accIds.add(con.AccountId);
                }
            }
        }

        accIds.remove(null);

        if (accIds.isEmpty()) {
            return;
        }

        List<Account> accountsToUpdate = new List<Account>();

        for (Account acc : [
            SELECT Id, Primary_Contact_Email__c,
                (SELECT Email FROM Contacts
                 WHERE Is_Primary__c = true LIMIT 1)
            FROM Account
            WHERE Id IN :accIds
        ]) {

            String primaryEmail = null;

            if (!acc.Contacts.isEmpty()) {
                primaryEmail = acc.Contacts[0].Email;
            }

            if (acc.Primary_Contact_Email__c != primaryEmail) {
                acc.Primary_Contact_Email__c = primaryEmail;
                accountsToUpdate.add(acc);
            }
        }

        if (!accountsToUpdate.isEmpty()) {
            update accountsToUpdate;
        }
    }
}