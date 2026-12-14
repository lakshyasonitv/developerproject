public with sharing class OrderPortalQueueable
    implements Queueable {

    private Set<Id> contactIds;

    public OrderPortalQueueable(Set<Id> contactIds) {
        this.contactIds = contactIds;
    }

    public void execute(QueueableContext context) {

        Profile portalProfile = [
            SELECT Id
            FROM Profile
            WHERE Name = 'Customer Community Login User'
            LIMIT 1
        ];

        List<Contact> contacts = [
            SELECT Id, FirstName, LastName, Email
            FROM Contact
            WHERE Id IN :contactIds
        ];

        Map<Id, User> existingUsers = new Map<Id, User>();

        for (User usr : [
            SELECT Id, ContactId, IsActive, ProfileId
            FROM User
            WHERE ContactId IN :contactIds
        ]) {
            existingUsers.put(usr.ContactId, usr);
        }

        List<User> usersToInsert = new List<User>();
        List<User> usersToUpdate = new List<User>();

        for (Contact con : contacts) {

            if (existingUsers.containsKey(con.Id)) {

                User usr = existingUsers.get(con.Id);

                if (usr.ProfileId != portalProfile.Id) {
                    System.debug('Unexpected portal profile: ' + con.Id);
                    continue;
                }

                if (!usr.IsActive) {
                    usr.IsActive = true;
                    usersToUpdate.add(usr);
                }

            } else {

                if (String.isBlank(con.Email)) {
                    System.debug('Missing Contact email: ' + con.Id);
                    continue;
                }

                User usr = new User(
                    FirstName = con.FirstName,
                    LastName = con.LastName,
                    Email = con.Email,
                    Username = con.Id + '.' +
                        UserInfo.getOrganizationId() + '@portal.example.com',
                    Alias = con.LastName.left(8),
                    CommunityNickname = 'Employer' + con.Id,
                    ContactId = con.Id,
                    ProfileId = portalProfile.Id,
                    IsActive = true,
                    TimeZoneSidKey = 'Asia/Kolkata',
                    LocaleSidKey = 'en_IN',
                    EmailEncodingKey = 'UTF-8',
                    LanguageLocaleKey = 'en_US'
                );

                usersToInsert.add(usr);
            }
        }

        Database.DMLOptions options = new Database.DMLOptions();

        options.EmailHeader.triggerUserEmail = false;
        options.EmailHeader.triggerOtherEmail = false;
        options.optAllOrNone = true;
        
        if (!usersToInsert.isEmpty()) {
            Database.insert(usersToInsert, options);
        }

        if (!usersToUpdate.isEmpty()) {
            Database.update(usersToUpdate, options);
        }
    }
}