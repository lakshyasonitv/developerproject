public without sharing class ContactDomain {

    public static void validatePrimaryContact(List<Contact> contacts) {

        Set<Id> accIds = new Set<Id>();
        Set<Id> conIds = new Set<Id>();

        for (Contact con : contacts) {
            accIds.add(con.AccountId);
            conIds.add(con.Id);
        }

        Set<Id> primaryAccounts = new Set<Id>();

        for (Contact con : [
            SELECT AccountId FROM Contact
            WHERE Is_Primary__c = true
            AND AccountId IN :accIds
            AND Id NOT IN :conIds
        ]) {
            primaryAccounts.add(con.AccountId);
        }

        for (Contact con : contacts) {
            if (con.Is_Primary__c && con.AccountId != null) {
                if (primaryAccounts.contains(con.AccountId)) {
                    con.addError('Primary contact already exists.');
                } else {
                    primaryAccounts.add(con.AccountId);
                }
            }
        }
    }
}