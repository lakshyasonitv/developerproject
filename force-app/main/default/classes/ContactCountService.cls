public without sharing class ContactCountService {

    public static void updateContactCount(
        List<Contact> newContacts,
        List<Contact> oldContacts
    ) {

        Set<Id> accIds = new Set<Id>();

        if (newContacts != null) {
            for (Contact con : newContacts) {
                accIds.add(con.AccountId);
            }
        }

        if (oldContacts != null) {
            for (Contact con : oldContacts) {
                accIds.add(con.AccountId);
            }
        }

        accIds.remove(null);

        List<Account> accounts = [
            SELECT Id, (SELECT Id FROM Contacts)
            FROM Account
            WHERE Id IN :accIds
        ];

        for (Account acc : accounts) {
            acc.Contact_Count__c = acc.Contacts.size();
        }

        update accounts;
    }
}