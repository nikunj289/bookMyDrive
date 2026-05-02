/**
 * @description Service class for customer lookup and Lead management operations.
 *              Handles finding customers by mobile number (Lead/Account) and creating new Leads.
 * @author Salesforce
 * @date 2026
 */
public with sharing class CustomerLookupService {
    
    /**
     * @description Custom exception for customer lookup operations
     */
    public class CustomerLookupException extends Exception {}
    
    /**
     * @description Wrapper class for customer lookup results
     */
    public class CustomerResult {
        public Id customerId { get; set; }
        public String customerName { get; set; }
        public String customerType { get; set; } // 'Lead' or 'Account'
        public String zipcode { get; set; }
        public String address { get; set; }
        public Boolean isExisting { get; set; }
        
        public CustomerResult() {
            this.isExisting = false;
        }
    }
    
    /**
     * @description Finds or creates a customer and always creates a Lead for enquiry
     * @param mobileNumber The mobile number to search for
     * @return CustomerResult containing customer details
     * @throws CustomerLookupException if the mobile number is invalid
     */
    public static CustomerResult findCustomerByMobile(String mobileNumber) {
        return findCustomerByMobile(mobileNumber, null, null);
    }
    
    /**
     * @description Finds or creates a customer and always creates a Lead for enquiry
     * @param mobileNumber The mobile number to search for
     * @param customerName Optional customer name for new record creation
     * @param zipcode Optional zipcode for new record creation
     * @return CustomerResult containing customer details
     * @throws CustomerLookupException if the mobile number is invalid
     */
    public static CustomerResult findCustomerByMobile(String mobileNumber, String customerName, String zipcode) {
        if (String.isBlank(mobileNumber)) {
            throw new CustomerLookupException('Mobile number cannot be blank');
        }
        
        // Normalize mobile number - remove non-digits
        String normalizedMobile = mobileNumber.replaceAll('[^0-9]', '');
        
        if (normalizedMobile.length() < 10) {
            throw new CustomerLookupException('Invalid mobile number format');
        }
        
        // Take last 10 digits if longer
        if (normalizedMobile.length() > 10) {
            normalizedMobile = normalizedMobile.right(10);
        }
        
        CustomerResult result = new CustomerResult();
        Id personAccountId = null;
        Id leadId = null;
        
        // Search for existing Person Account
        List<Account> accounts = [
            SELECT Id, Name, PersonMobilePhone, PersonMailingPostalCode, 
                   PersonMailingStreet, PersonMailingCity, PersonMailingState,
                   FirstName, LastName
            FROM Account
            WHERE IsPersonAccount = true
            AND PersonMobilePhone LIKE :('%' + normalizedMobile)
            WITH USER_MODE
            LIMIT 1
        ];
        
        if (!accounts.isEmpty()) {
            // Person Account exists
            Account foundAccount = accounts[0];
            personAccountId = foundAccount.Id;
            result.customerId = foundAccount.Id;
            result.customerName = foundAccount.Name;
            //result.customerType = 'Account';
            result.zipcode = foundAccount.PersonMailingPostalCode;
            result.address = buildAddress(
                foundAccount.PersonMailingStreet, 
                foundAccount.PersonMailingCity, 
                foundAccount.PersonMailingState
            );
            result.isExisting = true;
            
            // Always create a new Lead for this enquiry
            leadId = createLeadForEnquiry(
                foundAccount.LastName != null ? foundAccount.LastName : foundAccount.Name,
                normalizedMobile,
                foundAccount.PersonMailingPostalCode != null ? foundAccount.PersonMailingPostalCode : zipcode,
                personAccountId
            );
        } else {
            // Person Account doesn't exist - create it
            String nameForRecord = String.isNotBlank(customerName) ? customerName : 'Customer ' + normalizedMobile;
            personAccountId = createPersonAccountById(nameForRecord, normalizedMobile, zipcode);
            
            // Retrieve the created Person Account
            Account newAccount = [
                SELECT Id, Name, PersonMobilePhone, PersonMailingPostalCode,
                       PersonMailingStreet, PersonMailingCity, PersonMailingState,
                       LastName
                FROM Account
                WHERE Id = :personAccountId
                WITH USER_MODE
                LIMIT 1
            ];
            
            result.customerId = newAccount.Id;
            result.customerName = newAccount.Name;
            //result.customerType = 'Account';
            result.zipcode = newAccount.PersonMailingPostalCode;
            result.address = buildAddress(
                newAccount.PersonMailingStreet,
                newAccount.PersonMailingCity,
                newAccount.PersonMailingState
            );
            result.isExisting = false;
            
            // Create Lead for this enquiry
            leadId = createLeadForEnquiry(
                newAccount.LastName != null ? newAccount.LastName : newAccount.Name,
                normalizedMobile,
                newAccount.PersonMailingPostalCode,
                personAccountId
            );
        }
        
        return result;
    }
    
    /**
     * @description Creates a Person Account (returns ID)
     * @param fullName The full name for the Person Account
     * @param mobileNumber The mobile phone number
     * @param zipcode The postal code
     * @return Id of the created Person Account
     * @throws CustomerLookupException if creation fails
     */
    public static Id createPersonAccountById(String fullName, String mobileNumber, String zipcode) {
        if (String.isBlank(fullName)) {
            throw new CustomerLookupException('Name is required to create Person Account');
        }
        
        if (String.isBlank(mobileNumber)) {
            throw new CustomerLookupException('Mobile number is required to create Person Account');
        }
        
        // Split name into first and last
        List<String> nameParts = fullName.trim().split('\\s+');
        String firstName = nameParts.size() > 1 ? nameParts[0] : '';
        String lastName;
        if (nameParts.size() > 1) {
            List<String> lastNameParts = new List<String>();
            for (Integer i = 1; i < nameParts.size(); i++) {
                lastNameParts.add(nameParts[i]);
            }
            lastName = String.join(lastNameParts, ' ');
        } else {
            lastName = fullName;
        }
        
        Account newAccount = new Account(
            FirstName = firstName,
            LastName = lastName,
            PersonMobilePhone = mobileNumber,
            PersonMailingPostalCode = zipcode
        );
        
        try {
            insert as user newAccount;
            return newAccount.Id;
        } catch (DmlException e) {
            throw new CustomerLookupException('Failed to create Person Account: ' + e.getMessage(), e);
        }
    }
    
    /**
     * @description Creates a new Lead record for enquiry tracking
     * @param lastName The last name for the Lead
     * @param mobileNumber The mobile phone number
     * @param zipcode The postal code
     * @param relatedPersonAccountId Optional Person Account Id to link
     * @return Id of the created Lead
     * @throws CustomerLookupException if required fields are missing
     */
    public static Id createLeadForEnquiry(String lastName, String mobileNumber, String zipcode, Id relatedPersonAccountId) {
        if (String.isBlank(lastName)) {
            throw new CustomerLookupException('Last name is required to create Lead');
        }
        
        if (String.isBlank(mobileNumber)) {
            throw new CustomerLookupException('Mobile number is required to create Lead');
        }
        
        Lead newLead = new Lead(
            LastName = lastName,
            MobilePhone = mobileNumber,
            PostalCode = zipcode,
            Company = lastName + ' - Test Drive Enquiry',
            Status = 'Open - Not Contacted',
            LeadSource = 'Test Drive Booking',
            Description = relatedPersonAccountId != null ? 
                'Enquiry from existing customer. Person Account: ' + relatedPersonAccountId : 
                'New customer enquiry'
        );
        
        try {
            insert as user newLead;
            return newLead.Id;
        } catch (DmlException e) {
            throw new CustomerLookupException('Failed to create Lead: ' + e.getMessage(), e);
        }
    }
    
    /**
     * @description Creates a new Lead record (legacy method - kept for backward compatibility)
     * @param lastName The last name for the Lead
     * @param mobileNumber The mobile phone number
     * @param zipcode The postal code
     * @return Id of the created Lead
     * @throws CustomerLookupException if required fields are missing
     */
    public static Id createLead(String lastName, String mobileNumber, String zipcode) {
        return createLeadForEnquiry(lastName, mobileNumber, zipcode, null);
    }
    
    /**
     * Find or create customer by email
     * @param email Customer email
     * @return Account record (Person Account)
     */
    public static Account findOrCreateCustomerByEmail(String email) {
        if (String.isBlank(email)) {
            throw new CustomerLookupException('Email cannot be blank');
        }
        
        // Search for existing person account by email
        List<Account> existingAccounts = [
            SELECT Id, FirstName, LastName, PersonEmail, PersonMobilePhone, 
                   PersonContactId, IsPersonAccount
            FROM Account 
            WHERE PersonEmail = :email 
            AND IsPersonAccount = true 
            LIMIT 1
        ];
        
        if (!existingAccounts.isEmpty()) {
            return existingAccounts[0];
        }
        
        // Create new person account if not found
        Account newAccount = new Account();
        newAccount.FirstName = 'Customer';
        newAccount.LastName = email.split('@')[0]; // Use email prefix as last name
        newAccount.PersonEmail = email;
        
        try {
            insert newAccount;
            
            // Reload to get all Person Account fields
            return [
                SELECT Id, FirstName, LastName, PersonEmail, PersonMobilePhone, 
                       PersonContactId, IsPersonAccount
                FROM Account 
                WHERE Id = :newAccount.Id 
                LIMIT 1
            ];
        } catch (DmlException e) {
            throw new CustomerLookupException('Failed to create customer: ' + e.getMessage());
        }
    }
    
    /**
     * Find or create customer by mobile number and automatically create a lead
     * @param mobileNumber Customer mobile number
     * @return Account record (Person Account)
     */
    public static Account findOrCreateCustomerByMobile(String mobileNumber) {
        return findOrCreateCustomerByMobile(mobileNumber, null, null);
    }
    
    /**
     * Find or create customer by mobile number and automatically create a lead
     * @param mobileNumber Customer mobile number
     * @param firstName Customer first name (optional, used when creating new account)
     * @param lastName Customer last name (optional, used when creating new account)
     * @return Account record (Person Account)
     */
    public static Account findOrCreateCustomerByMobile(String mobileNumber, String firstName, String lastName) {
        if (String.isBlank(mobileNumber)) {
            throw new CustomerLookupException('Mobile number cannot be blank');
        }
        
        // Normalize mobile number (remove spaces, dashes, etc.)
        String normalizedMobile = normalizeMobileNumber(mobileNumber);
        
        // Search for existing person account by mobile number
        List<Account> existingAccounts = [
            SELECT Id, FirstName, LastName, PersonEmail, PersonMobilePhone, 
                   PersonContactId, IsPersonAccount
            FROM Account 
            WHERE PersonMobilePhone = :normalizedMobile 
            AND IsPersonAccount = true 
            LIMIT 1
        ];
        
        Account customerAccount;
        Boolean isNewCustomer = false;
        
        if (!existingAccounts.isEmpty()) {
            customerAccount = existingAccounts[0];
        } else {
            // Create new person account if not found
            isNewCustomer = true;
            customerAccount = createPersonAccountRecord(normalizedMobile, firstName, lastName);
        }
        
        // Create lead for this customer search
        createLeadForCustomer(customerAccount, normalizedMobile, isNewCustomer);
        
        return customerAccount;
    }
    
    /**
     * Normalize mobile number by removing non-digit characters except plus sign
     * @param mobileNumber Raw mobile number
     * @return Normalized mobile number
     */
    private static String normalizeMobileNumber(String mobileNumber) {
        if (String.isBlank(mobileNumber)) {
            return mobileNumber;
        }
        
        // Remove all characters except digits and plus sign at the beginning
        String normalized = mobileNumber.trim();
        normalized = normalized.replaceAll('[^0-9+]', '');
        
        // Ensure plus sign only at the beginning
        if (normalized.contains('+')) {
            normalized = '+' + normalized.replaceAll('\\+', '');
        }
        
        return normalized;
    }
    
    /**
     * Create a new person account (returns Account object)
     * @param mobileNumber Normalized mobile number
     * @param firstName Customer first name
     * @param lastName Customer last name
     * @return Newly created Account record
     */
    private static Account createPersonAccountRecord(String mobileNumber, String firstName, String lastName) {
        Account newAccount = new Account();
        newAccount.FirstName = String.isNotBlank(firstName) ? firstName : 'Customer';
        newAccount.LastName = String.isNotBlank(lastName) ? lastName : 'User_' + String.valueOf(System.now().getTime()).substring(7);
        newAccount.PersonMobilePhone = mobileNumber;
        
        try {
            insert newAccount;
            
            // Reload to get all Person Account fields
            return [
                SELECT Id, FirstName, LastName, PersonEmail, PersonMobilePhone, 
                       PersonContactId, IsPersonAccount
                FROM Account 
                WHERE Id = :newAccount.Id 
                LIMIT 1
            ];
        } catch (DmlException e) {
            throw new CustomerLookupException('Failed to create customer: ' + e.getMessage());
        }
    }
    
    /**
     * Create a lead record for customer search tracking
     * @param customerAccount Customer account record
     * @param mobileNumber Mobile number used for search
     * @param isNewCustomer Whether this is a newly created customer
     */
    private static void createLeadForCustomer(Account customerAccount, String mobileNumber, Boolean isNewCustomer) {
        try {
            Lead newLead = new Lead();
            newLead.FirstName = customerAccount.FirstName;
            newLead.LastName = customerAccount.LastName;
            newLead.Phone = mobileNumber;
            newLead.Company = customerAccount.FirstName + ' ' + customerAccount.LastName;
            newLead.Status = 'New';
            newLead.LeadSource = 'Customer Lookup';
            newLead.Description = 'Auto-generated lead from customer lookup. ' + 
                                 (isNewCustomer ? 'New customer created.' : 'Existing customer searched.');
            
            // Link lead to account if email is available
            if (String.isNotBlank(customerAccount.PersonEmail)) {
                newLead.Email = customerAccount.PersonEmail;
            }
            
            insert newLead;
        } catch (DmlException e) {
            // Log error but don't fail the main operation
            System.debug(LoggingLevel.ERROR, 'Failed to create lead: ' + e.getMessage());
            // In production, consider using a proper logging framework
        }
    }
    
    /**
     * @description Converts a Lead to a Person Account
     * @param leadId The Id of the Lead to convert
     * @return Id of the created Account
     * @throws CustomerLookupException if conversion fails
     */
    public static Id convertLeadToPersonAccount(Id leadId) {
        if (leadId == null) {
            throw new CustomerLookupException('Lead Id cannot be null');
        }
        
        // Verify Lead exists and is not already converted
        List<Lead> leads = [
            SELECT Id, IsConverted
            FROM Lead
            WHERE Id = :leadId
            WITH USER_MODE
            LIMIT 1
        ];
        
        if (leads.isEmpty()) {
            throw new CustomerLookupException('Lead not found');
        }
        
        if (leads[0].IsConverted) {
            throw new CustomerLookupException('Lead is already converted');
        }
        
        Database.LeadConvert leadConvert = new Database.LeadConvert();
        leadConvert.setLeadId(leadId);
        leadConvert.setDoNotCreateOpportunity(true);
        leadConvert.setConvertedStatus('Qualified');
        
        try {
            Database.LeadConvertResult result = Database.convertLead(leadConvert, AccessLevel.USER_MODE);
            
            if (!result.isSuccess()) {
                String errorMsg = 'Lead conversion failed: ';
                for (Database.Error error : result.getErrors()) {
                    errorMsg += error.getMessage() + '; ';
                }
                throw new CustomerLookupException(errorMsg);
            }
            
            return result.getAccountId();
        } catch (DmlException e) {
            throw new CustomerLookupException('Failed to convert Lead: ' + e.getMessage(), e);
        }
    }
    
    /**
     * @description Builds a formatted address string from components
     * @param street Street address
     * @param city City
     * @param state State
     * @return Formatted address string
     */
    private static String buildAddress(String street, String city, String state) {
        List<String> addressParts = new List<String>();
        
        if (String.isNotBlank(street)) {
            addressParts.add(street);
        }
        if (String.isNotBlank(city)) {
            addressParts.add(city);
        }
        if (String.isNotBlank(state)) {
            addressParts.add(state);
        }
        
        return String.join(addressParts, ', ');
    }
}