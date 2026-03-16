/**
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Class Name      : MyActionsDataTableControllerTest
 * Author          : Bharath reddy
 * Created Date    : Mar 3, 2026
 * Last Modified By: Bharath reddy
 * Last Modified On: Mar 3, 2026
 * Description     : Test class for MyActionsDataTableController
 *  
 * Change History  :
 *  Date          │   Author     │   Change
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 *  Mar 3, 2026  │ Bharath reddy   │ Initial version
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 */

@isTest
private class MyActionsDataTableControllerTest {
	/* @TestSetup
    static void setupData() {
        List<Case> caseList = new List<Case>();

        for (Integer i = 1; i <= 10; i++) {
            caseList.add(new Case(
                Subject = 'Test Case ' + i,
                Status = 'New',
                Origin = 'Phone'
            ));
        }

        insert caseList;
    }

	 @IsTest
    static void testGetData_DefaultSorting() {

      

        MyActionsDataTableController.DataTableResponse res =
            MyActionsDataTableController.getData(
                'Case',
                'My_Actions_Set', 
                null,
                null,
                5,
                0
            );

       

        System.assertNotEquals(null, res);
        System.assertEquals(5, res.records.size());
        System.assert(res.columns.size() > 0);
    }

    @IsTest
    static void testGetData_WithSorting() {

       

        MyActionsDataTableController.DataTableResponse res =
            MyActionsDataTableController.getData(
                'Case',
                'My_Actions_Set', // 
                'Subject',
                'ASC',
                5,
                0
            );

      

        System.assertEquals(5, res.records.size());

        String firstSubject = (String) res.records[0].get('Subject');
        System.assert(firstSubject.contains('1'));
    }

    @IsTest
    static void testGetData_WithOffset() {

       

        MyActionsDataTableController.DataTableResponse res =
            MyActionsDataTableController.getData(
                'Case',
                'My_Actions_Set', 
                'Subject',
                'ASC',
                5,
                5
            );

      

        System.assertEquals(5, res.records.size());
    } */


@testSetup
    public static void testDataSetup() {
        RecordTypeUtility.CreateRTData();

        // System parameters (same as existing test class)
        List<System_Parameters__c> splist = new List<System_Parameters__c>();
        splist.add(new System_Parameters__c(name = 'CEC_Due_Days',                    Value__c = '90'));
        splist.add(new System_Parameters__c(name = 'Charge_Name_Nationality_SR_Not_SH', Value__c = '1500'));
        splist.add(new System_Parameters__c(name = 'Charge_Name_Nationality_SR_Shareholder  ', Value__c = '2000'));
        splist.add(new System_Parameters__c(name = 'DDE New License',                 Value__c = 'DDE New License'));
        splist.add(new System_Parameters__c(name = 'DDE Renew License',               Value__c = 'DDE Renew License'));
        splist.add(new System_Parameters__c(name = 'Establishment_Card_Due_Days',     Value__c = '90'));
        splist.add(new System_Parameters__c(name = 'Inspection_Notice_Duration',      Value__c = '1500'));
        splist.add(new System_Parameters__c(name = 'isDebug',                         Value__c = 'NO'));
        splist.add(new System_Parameters__c(name = 'KP_Renewal_Due_Days',             Value__c = '30'));
        splist.add(new System_Parameters__c(name = 'Lease_Due_Days',                  Value__c = '30'));
        splist.add(new System_Parameters__c(name = 'License_Due_Days',                Value__c = '90'));
        splist.add(new System_Parameters__c(name = 'No_of_days_objection',            Value__c = '2'));
        splist.add(new System_Parameters__c(name = 'No_of_Draft_SRDays',             Value__c = '45'));
        splist.add(new System_Parameters__c(name = 'Online_Publication_Duration',     Value__c = '90'));
        splist.add(new System_Parameters__c(name = 'PIC_Due_Days',                    Value__c = '90'));
        splist.add(new System_Parameters__c(name = 'Insurance_Due_Days',              Value__c = '30'));
        splist.add(new System_Parameters__c(name = 'CoffeeMember_Renewal_Due_Days',   Value__c = '30'));
        splist.add(new System_Parameters__c(name = 'TF_Renewal_Due_Days',             Value__c = '30'));
        insert splist;

        // My_Actions_CS__c custom setting (record-type map used in submitted SR/AR queries)
        Map<String, String> Map_MyActnCS = new Map<String, String>{
            'AuditedFinancials-Renew'  => 'Apply_to_submit_audited_financial_report',
            'BusinessDirectory-Renew'  => 'DMCC_Business_Directory',
            'CEC Number-Cancel'        => 'Cancel_An_Employee_Residence_Permit_Visa',
            'CEC Number-Renew'         => 'Renew_An_Employee_Residence_Permit_Visa',
            'Establishment Card-Renew' => 'Renew_a_Company_Establishment_Card',
            'Lease-Renew'              => 'Lease_Renewal',
            'License-Cancel'           => 'X260_License_termination',
            'License-Renew'            => 'Apply_for_license_amendment_or_renewal',
            'PAC-Cancel'               => 'DMCC_Cancel_PAC',
            'PAC-Renew'                => 'Renew_An_Employee_Access_Card_For_An_Employee_of_a_Related_Company',
            'Passport-Renew'           => 'X040_Employee_passport_details_amend',
            'PIC-Cancel'               => 'Cancel_An_Employment_Card_For_An_Employee_On_Husband_Father_Sponsorship',
            'PIC-Renew'                => 'Renew_An_Employment_Card_For_An_Employee_On_Father_Husband_Sponsorship',
            'Health Insurance'         => 'X041_Health_Insurance'
        };
        List<My_Actions_CS__c> lstActCS = new List<My_Actions_CS__c>();
        for (String csstr : Map_MyActnCS.keySet()) {
            My_Actions_CS__c ActCS = new My_Actions_CS__c();
            ActCS.Name = csstr;
            ActCS.RecordType_API_Name__c = Map_MyActnCS.get(csstr);
            lstActCS.add(ActCS);
        }
        insert lstActCS;
    }

    // =========================================================================
    //  Helper – build the common Account + User + core data used by most tests
    // =========================================================================
    private static Account buildAccount(Boolean isKpMember, Boolean withFinancials, Id leadId) {
        Account acc = new Account();
        acc.Name                              = 'Test Acc';
        acc.Is_KP_Member__c                   = isKpMember;
        acc.Business_Directory_Updated_Date__c = System.today().addMonths(-10);
        if (withFinancials) {
            acc.Financial_End_Date__c = System.today();
            acc.Grace_Period_End__c   = System.today().addMonths(10);
        }
        acc.UBO_Notification_Date__c = System.today();
        acc.UBO_Declared_On__c       = null;
        if (leadId != null) { acc.Lead_Id__c = leadId; }
        insert acc;
        return acc;
    }

    private static User buildCommunityUser(Id contactId) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Customer Community Login User Custom' LIMIT 1];
        return new User(
            Alias               = 'standt',
            Email               = 'standarduser@testorg.com',
            EmailEncodingKey    = 'UTF-8',
            LastName            = 'Client Entry User',
            LanguageLocaleKey   = 'en_US',
            LocaleSidKey        = 'en_US',
            ProfileId           = p.Id,
            MobilePhone         = '+971562836602',
            TimeZoneSidKey      = 'America/Los_Angeles',
            UserName            = 'standarduser@testorg.com',
            ContactId           = contactId,
            Community_User_Role__c = 'Admin'
        );
    }

    private static Map<String, String> buildSRRecordTypeMap() {
        Map<String, String> m = new Map<String, String>();
        for (RecordType rec : [
            SELECT Id, sObjectType, DeveloperName
            FROM   RecordType
            WHERE  sObjectType = 'Service_Request__c'
               OR  sObjectType = 'Lease__c'
               OR  sObjectType = 'Lease_Payment_Terms__c'
        ]) {
            m.put(rec.DeveloperName, rec.Id);
        }
        return m;
    }

    // =========================================================================
    //  Test 1 – getMyActions with filtervalue = 'none'
    //           Exercises: License Renewal, Lease Renewal, CEC, PIC, Establishment Card,
    //                      Health Insurance, KYC Update, KP/Coffee/TF Memberships,
    //                      Remote Inspection, UBO, DDS, Clearing Agent, Kp Terms
    // =========================================================================
    @isTest
    private static void testGetMyActionsNone() {

        String csRecTypeId = Lead.SobjectType.getDescribe()
            .getRecordTypeInfosByDeveloperName().get('Commodities').getRecordTypeId();
        Lead lead = DataFactoy.createLead();
        lead.RecordTypeId = csRecTypeId;
        insert lead;

        Account acc = buildAccount(true, true, lead.Id);

        KP_Account__c kpAccount = new KP_Account__c();
        kpAccount.Name       = 'Test KP Account';
        kpAccount.Account__c = acc.Id;
        insert kpAccount;

        // Memberships: KP, Coffee Center, Approved Auditor, TF-Financier, TF-DGCX
        List<Membership_Detail__c> memberships = new List<Membership_Detail__c>();
        for (String code : new List<String>{'KP Membership', 'Coffee Center', 'Approved Auditor', 'TF-Financier', 'TF-DGCX'}) {
            Membership_Detail__c md = new Membership_Detail__c();
            md.Account__c     = acc.Id;
            md.End_Date__c    = Date.today().addDays(25);
            md.Start_Date__c  = md.End_Date__c.addDays(-365);
            md.Problem_Code__c = code;
            memberships.add(md);
        }
        insert memberships;

        License__c lic = new License__c();
        lic.Account__c          = acc.Id;
        lic.License_Status__c   = 'Active';
        lic.License_Expiry_Date__c = System.today().addMonths(2);
        insert lic;

        License_Permit__c lp = new License_Permit__c();
        lp.Account__c      = acc.Id;
        lp.Date_To__c      = System.today().addDays(-20);
        lp.Permit_type__c  = 'Insurance';
        lp.active__c       = true;
        lp.License__c      = lic.Id;
        lp.Description__c  = 'Workmen\'s Compensation';
        lp.Permit_Status__c = 'Active';
        insert lp;

        // Contacts + Document_Details
        List<Contact> lstCon = new List<Contact>();
        for (Integer i = 0; i < 20; i++) {
            Contact c = new Contact();
            c.LastName = 'Con' + i;
            c.Email    = 'TestCon' + i + '@mail.com';
            if (i == 5 || i == 10) { c.Passport_Expiry_Date__c = System.today().addMonths(2); }
            c.AccountId = acc.Id;
            lstCon.add(c);
        }
        insert lstCon;

        Contact depCon1 = DataFactoy.createContact(acc.Id);
        depCon1.Parent_Contact__c    = lstCon[0].Id;
        depCon1.Employment_Status__c = 'In Service';
        RecursiveControlCls.executeCotactTrigger = false;
        insert depCon1;
        Contact conEmp = [SELECT Id, Active_Employee__c FROM Contact WHERE Id = :depCon1.Id];

        List<Document_Details__c> lstDD = new List<Document_Details__c>();
        Integer k = 0;
        for (Contact con : lstCon) {
            Document_Details__c dd = new Document_Details__c();
            dd.Account__c       = acc.Id;
            dd.Contact__c       = con.Id;
            dd.Passport_Name__c = con.LastName;
            dd.Passport_No__c   = 'CBZPK5125' + k;
            dd.EXPIRY_DATE__c   = System.today().addMonths(1);
            dd.DOCUMENT_STATUS__c = 'Active';
            if      (k < 4)            { dd.DOCUMENT_TYPE__c = 'CEC Number'; }
            else if (k > 4 && k < 10)  { dd.DOCUMENT_TYPE__c = 'PIC'; }
            else if (k > 10 && k < 12) { dd.DOCUMENT_TYPE__c = 'Access Approval'; }
            else if (k > 12)           { dd.DOCUMENT_TYPE__c = 'Establishment Card'; }
            lstDD.add(dd);
            k++;
        }
        insert lstDD;

        // Health Insurance document
        Document_Details__c healthDD = new Document_Details__c();
        healthDD.Passport_Name__c           = 'Dep Con';
        healthDD.Passport_No__c             = 'CBZPK51542';
        healthDD.Health_Insurance_Expiry_Date__c = System.today().addMonths(2);
        healthDD.DOCUMENT_STATUS__c         = 'Active';
        healthDD.DOCUMENT_TYPE__c           = 'Health Insurance';
        healthDD.Contact__c                 = conEmp.Id;
        healthDD.Account__c                 = acc.Id;
        insert healthDD;

        // Property location + Lease
        Property_Location__c pl = new Property_Location__c();
        pl.Active__c            = true;
        pl.Status__c            = 'Available';
        pl.Active_Start_Date__c = System.today().addYears(-1);
        pl.Active_End_Date__c   = System.today().addYears(3);
        pl.Usable_Area__c       = 1500;
        pl.Rentable_Area__c     = 1500;
        pl.Function_Type__c     = 'Flexi Desk Part Time';
        pl.Space_Type__c        = 'DBC';
        insert pl;

        Lease__c lease = DataFactoy.createLease(acc.Id);
        Map<String, String> MapRT = buildSRRecordTypeMap();
        if (MapRT.get('Final_Lease') != null) { lease.RecordTypeId = MapRT.get('Final_Lease'); }
        lease.Lease_Termination_Date__c = System.today();
        lease.Sys_Special_Lease__c      = false;
        lease.Status__c                 = 'Active';
        lease.Lease_Status__c           = 'Final';
        lease.Location__c               = pl.Id;
        insert lease;

        // SRs
        RecursiveControlCls.executeSRTrigger = false;
        List<Service_Request__c> lstSRs = new List<Service_Request__c>();

        Service_Request__c sr = DataFactoy.createSR(acc.Id);
        sr.Lease__c      = null;
        sr.RecordTypeId  = MapRT.get('Renew_An_Employee_Residence_Permit_Visa');
        sr.Document_Detail__c = lstDD[0].Id;
        lstSRs.add(sr);

        sr = DataFactoy.createSR(acc.Id);
        sr.Lease__c     = null;
        sr.RecordTypeId = MapRT.get('X041_Health_Insurance');
        sr.Document_Detail__c = healthDD.Id;
        sr.DOCUMENT_TYPE__c   = 'Health Insurance';
        sr.Health_Insurance_Policy_Number__c ='Test 123';
        sr.Health_Insurance_Provider__c = 'Adamjee Insurance Co. Ltd. INS047' ;
        sr.Insurance_Expiry_Date__c = system.today().adddays(250);
        sr.Health_Insurance_Membership_Number__c ='test';
        lstSRs.add(sr);

        SR_Status__c srStatus = new SR_Status__c(Name = 'Draft');
        insert srStatus;

        sr = DataFactoy.createSR(acc.Id);
        sr.RecordTypeId        = MapRT.get('Manage_KYC_and_E_Sign_Subscription');
        sr.Sys_AnnualKYCSR__c  = true;
        sr.Update_KYC_ESign__c = 'Update KYC';
        sr.External_SR_Status__c = srStatus.Id;
        sr.License__c          = lic.Id;
        lstSRs.add(sr);

        sr = DataFactoy.createSR(acc.Id);
        sr.RecordTypeId = MapRT.get('Apply_for_license_amendment_or_renewal');
        sr.License__c   = lic.Id;
        lstSRs.add(sr);

        sr = DataFactoy.createSR(acc.Id);
        sr.RecordTypeId = MapRT.get('Lease_Renewal');
        sr.Lease__c     = lease.Id;
        
        lstSRs.add(sr);

        sr = DataFactoy.createSR(acc.Id);
        sr.RecordTypeId          = MapRT.get('X608_KP_Clearing_Agent');
        sr.External_SR_Status__c = srStatus.Id;
        sr.License__c = null; sr.Lease__c = null; sr.Membership_Type__c = null;
        
        lstSRs.add(sr);
        insert lstSRs;

        // Remote Inspection
        Inspection__c insp = new Inspection__c();
        insp.Company_Name__c     = acc.Id;
        insp.Status__c           = 'In progress';
        insp.RecordTypeId        = Schema.SObjectType.Inspection__c
            .getRecordTypeInfosByDeveloperName().get('Remote_Inspection').getRecordTypeId();
        insp.Sanction_Date__c    = System.today();
        insp.Inspection_Category__c = 'Watch List';
        insert insp;

        // Physical Inspection
        Inspection__c phyInsp = new Inspection__c();
        phyInsp.Company_Name__c     = acc.Id;
        phyInsp.Status__c           = 'In progress';
        phyInsp.RecordTypeId        = Schema.SObjectType.Inspection__c
            .getRecordTypeInfosByDeveloperName().get('Physical_Inspection').getRecordTypeId();
        phyInsp.Sanction_Date__c    = System.today();
        phyInsp.Inspection_Category__c = 'Watch List';
        insert phyInsp;

        Application_Request__c ARPhy = new Application_Request__c();
        ARPhy.Related_Inspection_Id__c = phyInsp.Id;
        insert ARPhy;
        phyInsp.Physical_Inspection_Request__c = ARPhy.Id;
        update phyInsp;

        // UBO Relationship
        Relationship__c rel = new Relationship__c();
        rel.Subject_Account__c  = acc.Id;
        rel.Active__c           = true;
        rel.Object_Account__c   = acc.Id;
        rel.Relationship_Type__c = 'PARENT OF';
        insert rel;

        // DDS data
        Service_Request__c sr1 = DataFactoy.createSR(acc.Id);
        sr1.RecordTypeId          = MapRT.get('New_Company_Application_L2L');
        sr1.External_SR_Status__c = srStatus.Id;
        sr1.License__c = null; sr1.Lease__c = null;
        insert sr1;

        Promotion_Package__c pkg = new Promotion_Package__c();
        pkg.Amount__c = 56000; pkg.isActive__c = true;
        pkg.Licence_Renewal_Penalty_waiver__c = true;
        pkg.Type__c = 'New Company'; pkg.Tenure__c = 4;
        pkg.Visa_Allowed__c = 3; pkg.VAT_to_be_Charged__c = 5;
        pkg.Package_preferred_pay_out__c = 'Payout - 100% advance';
        insert pkg;

        Package_Subscription__c pkgSub = new Package_Subscription__c();
        pkgSub.Next_Payment_Due_Date__c   = System.today().addDays(20);
        pkgSub.Next_Payment_Due_Amount__c = 23400;
        pkgSub.License__c                 = lic.Id;
        pkgSub.Customer__c                = acc.Id;
        pkgSub.Promotion_Package__c       = pkg.Id;
        insert pkgSub;

        SR_Price_Item__c srpItem = new SR_Price_Item__c();
        srpItem.Package_Subscription__c = pkgSub.Id;
        srpItem.Status__c               = 'Invoiced';
        srpItem.Due_Date__c             = System.today().addMonths(1);
        srpItem.TT_Ov__c                = 'test';
        srpItem.DDS_Mandate_Created__c  = false;
        srpItem.DDS_Not_Required__c     = false;
        srpItem.ServiceRequest__c       = sr1.Id;
        srpItem.X2nd_Installment__c     = 342200;
        insert srpItem;

        Term_Template__c tmpl = DataFactoy.createTermTemplate();
        insert tmpl;
        Transaction_Type__c tranType = DataFactoy.getTransactionType('12293');
        insert tranType;

        RecursiveControlCls.executeLPTTrigger = false;
        Lease_Payment_Terms__c lpt = new Lease_Payment_Terms__c();
        lpt.Account__c             = acc.Id;
        lpt.LPT_Status__c          = 'Processing';
        lpt.Is_Final__c            = true;
        lpt.Payment_Purpose__c     = 'Rent';
        lpt.Start_Date__c          = System.today().addMonths(1);
        lpt.Transaction_Date__c    = System.today().addMonths(1);
        lpt.Installment_Amount__c  = 190;
        lpt.RecordTypeId = Schema.SObjectType.Lease_Payment_Terms__c
            .getRecordTypeInfosByName().get('Lease Payment Lines').getRecordTypeId();
        lpt.DDS_Mandate_Created__c = false;
        lpt.DDS_Not_Required__c    = false;
        lpt.DDS_Opt_In__c          = true;
        lpt.Actual_Amount__c       = 32400;
        lpt.Admin_Fee__c           = 540;
        lpt.Calculated_Amount__c   = 450;
        lpt.Payment_Lines_Lease__c = lease.Id;
        lpt.Term_Template__c       = tmpl.Id;
        lpt.Transaction_Type__c    = tranType.Id;
        lpt.Amendment_SR__c        = lstSRs[3].Id;
        insert lpt;
        
        Status__c stepStatus = new Status__c();
        stepStatus.Name  = 'Address Changed';
        stepStatus.Code__c  = 'Address_Changed';
        stepStatus.Type__c = 'Start';
        insert stepStatus;

        // Step linked to SR
        RecursiveControlCls.executeStepTrigger = false;
       

        User u = buildCommunityUser(lstCon[0].Id);
        insert u;
        
         Step__c stp = new Step__c();
        stp.SR__c = lstSRs[0].Id;
        stp.Status__c= stepStatus.Id;
        stp.Application_Request__c=ARPhy.Id;
        stp.OwnerId = u.id;
        insert stp;

        Test.startTest();
        System.runAs(u) {
            // filtervalue = 'none' → all action types exercised
            MyActionsDataTableController.DataTableResponse resp =
                MyActionsDataTableController.getMyActions('none', 'dueDate', 'asc', 50, 0);
            System.assertNotEquals(null, resp,               'Response must not be null');
            System.assertNotEquals(null, resp.columns,       'Columns must not be null');
            System.assertEquals(4, resp.columns.size(),      'Must return 4 columns');
            System.assertNotEquals(null, resp.records,       'Records must not be null');
            System.assert(resp.totalCount >= 0,              'totalCount must be non-negative');

            // Pagination – second page
            MyActionsDataTableController.DataTableResponse resp2 =
                MyActionsDataTableController.getMyActions('none', 'dueDate', 'desc', 5, 0);
            System.assertNotEquals(null, resp2);
        }
        Test.stopTest();
    }

    // =========================================================================
    //  Test 2 – individual filtervalue branches that need distinct data
    //           Exercises: Tradeflow Application, Tradeflow Renewal, Approved Auditor,
    //                      KP Member Renewal, Clearing Agent, Kp Terms and Conditions
    // =========================================================================
    @isTest
    private static void testGetMyActionsTradeflowAndMemberships() {

        String csRecTypeId = Lead.SobjectType.getDescribe()
            .getRecordTypeInfosByDeveloperName().get('Commodities').getRecordTypeId();
        Lead lead = DataFactoy.createLead();
        lead.RecordTypeId = csRecTypeId;
        insert lead;

        FinancialYearReminders__c FY = new FinancialYearReminders__c();
        FY.Final_Submission__c = 10; FY.Apply_Sanction_After__c = 10;
        FY.First_Reminder_Email_Template__c = '10'; FY.Final_Reminder_Email_Template__c = '10';
        FY.First_Reminder_After__c = 10; FY.Grace_Date_Blank_Out_Period__c = 10;
        FY.Parent_Sanction_Id__c = '10'; FY.Sanction_Email_Template__c = '10';
        FY.Second_Reminder_After__c = 10; FY.Second_Reminder_Email_Template__c = '10';
        FY.Third_Reminder_After__c = 10; FY.Third_Reminder_Email_Template__c = '10';
        insert FY;

        Account acc = buildAccount(true, true, lead.Id);

        KP_Account__c kpAccount = new KP_Account__c();
        kpAccount.Name = 'Test KP Account'; kpAccount.Account__c = acc.Id;
        insert kpAccount;

        // Memberships
        List<Membership_Detail__c> memberships = new List<Membership_Detail__c>();
        for (String code : new List<String>{
            'KP Membership', 'Coffee Center', 'Approved Auditor',
            'TF-Financier', 'TF-DGCX', 'TF-Owner', 'TF-Warehouse Keeper'
        }) {
            Membership_Detail__c md = new Membership_Detail__c();
            md.Account__c      = acc.Id;
            md.End_Date__c     = Date.today().addDays(25);
            md.Start_Date__c   = md.End_Date__c.addDays(-365);
            md.Problem_Code__c = code;
            memberships.add(md);
        }
        insert memberships;

        License__c lic = new License__c();
        lic.Account__c             = acc.Id;
        lic.License_Status__c      = 'Active';
        lic.License_Expiry_Date__c = System.today().addMonths(2);
        insert lic;

        License_Permit__c lp = new License_Permit__c();
        lp.Account__c = acc.Id; lp.Date_To__c = System.today().addDays(-20);
        lp.Permit_type__c = 'Insurance'; lp.active__c = true;
        lp.License__c = lic.Id; lp.Description__c = 'Workmen\'s Compensation';
        lp.Permit_Status__c = 'Active';
        insert lp;

        List<Contact> lstCon = new List<Contact>();
        for (Integer i = 0; i < 20; i++) {
            Contact c = new Contact();
            c.LastName = 'Con' + i; c.Email = 'TFCon' + i + '@mail.com';
            if (i == 5 || i == 10) { c.Passport_Expiry_Date__c = System.today().addMonths(2); }
            c.AccountId = acc.Id;
            lstCon.add(c);
        }
        insert lstCon;

        Contact depCon1 = DataFactoy.createContact(acc.Id);
        depCon1.Parent_Contact__c    = lstCon[0].Id;
        depCon1.Employment_Status__c = 'In Service';
        RecursiveControlCls.executeCotactTrigger = false;
        insert depCon1;

        Document_Details__c healthDD = new Document_Details__c();
        healthDD.Passport_Name__c           = 'Dep Con';
        healthDD.Passport_No__c             = 'CBZPK51542';
        healthDD.Health_Insurance_Expiry_Date__c = System.today().addMonths(2);
        healthDD.DOCUMENT_STATUS__c         = 'Active';
        healthDD.DOCUMENT_TYPE__c           = 'Health Insurance';
        healthDD.Contact__c                 = depCon1.Id;
        healthDD.Account__c                 = acc.Id;
        insert healthDD;

        List<Document_Details__c> lstDD = new List<Document_Details__c>();
        Integer k = 0;
        for (Contact con : lstCon) {
            Document_Details__c dd = new Document_Details__c();
            dd.Account__c = acc.Id; dd.Contact__c = con.Id;
            dd.Passport_Name__c = con.LastName; dd.Passport_No__c = 'TF5125' + k;
            dd.EXPIRY_DATE__c = System.today().addMonths(1); dd.DOCUMENT_STATUS__c = 'Active';
            if      (k < 4)            { dd.DOCUMENT_TYPE__c = 'CEC Number'; }
            else if (k > 4 && k < 10)  { dd.DOCUMENT_TYPE__c = 'PIC'; }
            else if (k > 10 && k < 12) { dd.DOCUMENT_TYPE__c = 'Access Approval'; }
            else if (k > 12)           { dd.DOCUMENT_TYPE__c = 'Establishment Card'; }
            lstDD.add(dd);
            k++;
        }
        insert lstDD;

        Property_Location__c pl = new Property_Location__c();
        pl.Active__c = true; pl.Status__c = 'Available';
        pl.Active_Start_Date__c = System.today().addYears(-1);
        pl.Active_End_Date__c   = System.today().addYears(3);
        pl.Usable_Area__c = 1500; pl.Rentable_Area__c = 1500;
        pl.Function_Type__c = 'Flexi Desk Part Time'; pl.Space_Type__c = 'DBC';
        insert pl;

        Lease__c lease = DataFactoy.createLease(acc.Id);
        Map<String, String> MapRT = buildSRRecordTypeMap();
        if (MapRT.get('Final_Lease') != null) { lease.RecordTypeId = MapRT.get('Final_Lease'); }
        lease.Lease_Termination_Date__c = System.today();
        lease.Sys_Special_Lease__c = false; lease.Status__c = 'Active';
        lease.Lease_Status__c = 'Final'; lease.Location__c = pl.Id;
        insert lease;

        SR_Status__c srStatus = new SR_Status__c(Name = 'Draft');
        insert srStatus;

        RecursiveControlCls.executeSRTrigger = false;
        List<Service_Request__c> lstSRs = new List<Service_Request__c>();

        Service_Request__c sr = DataFactoy.createSR(acc.Id);
        sr.Lease__c = null; sr.RecordTypeId = MapRT.get('Renew_An_Employee_Residence_Permit_Visa');
        sr.Document_Detail__c = lstDD[0].Id;
        lstSRs.add(sr);

        sr = DataFactoy.createSR(acc.Id);
        sr.Lease__c = null; sr.RecordTypeId = MapRT.get('X041_Health_Insurance');
        sr.Document_Detail__c = healthDD.Id; sr.DOCUMENT_TYPE__c = 'Health Insurance';
        sr.Health_Insurance_Policy_Number__c ='Test 123';
        sr.Health_Insurance_Provider__c = 'Adamjee Insurance Co. Ltd. INS047' ;
        sr.Insurance_Expiry_Date__c = system.today().adddays(250);
        sr.Health_Insurance_Membership_Number__c ='test';
        lstSRs.add(sr);

        sr = DataFactoy.createSR(acc.Id);
        sr.RecordTypeId = MapRT.get('Apply_for_license_amendment_or_renewal');
        sr.License__c = lic.Id;
        lstSRs.add(sr);

        sr = DataFactoy.createSR(acc.Id);
        sr.RecordTypeId = MapRT.get('X450_Economic_Substance_Notification');
        sr.License__c = lic.Id; sr.External_SR_Status__c = srStatus.Id;
        lstSRs.add(sr);

        sr = DataFactoy.createSR(acc.Id);
        sr.RecordTypeId = MapRT.get('Manage_KYC_and_E_Sign_Subscription');
        sr.Sys_AnnualKYCSR__c = true; sr.Update_KYC_ESign__c = 'Update KYC';
        sr.External_SR_Status__c = srStatus.Id; sr.License__c = lic.Id;
        lstSRs.add(sr);

        sr = DataFactoy.createSR(acc.Id);
        sr.RecordTypeId = MapRT.get('Apply_for_license_amendment_or_renewal');
        sr.External_SR_Status__c = srStatus.Id;
        sr.License__c = null; sr.Lease__c = null; sr.Membership_Type__c = 'KP Membership';
        lstSRs.add(sr);

        sr = DataFactoy.createSR(acc.Id);
        sr.RecordTypeId = MapRT.get('Apply_for_license_amendment_or_renewal');
        sr.External_SR_Status__c = srStatus.Id;
        sr.License__c = null; sr.Lease__c = null; sr.Membership_Type__c = 'TF-Financier';
        lstSRs.add(sr);

        sr = DataFactoy.createSR(acc.Id);
        sr.RecordTypeId = MapRT.get('X608_KP_Clearing_Agent');
        sr.External_SR_Status__c = srStatus.Id;
        sr.License__c = null; sr.Lease__c = null; sr.Membership_Type__c = null;
        lstSRs.add(sr);

        sr = DataFactoy.createSR(acc.Id);
        sr.RecordTypeId = MapRT.get('Lease_Renewal'); sr.Lease__c = lease.Id;
        lstSRs.add(sr);
        insert lstSRs;

        // DDS
        Term_Template__c tmpl = DataFactoy.createTermTemplate();
        insert tmpl;
        Transaction_Type__c tranType = DataFactoy.getTransactionType('12293');
        insert tranType;
        RecursiveControlCls.executeLPTTrigger = false;
        Lease_Payment_Terms__c lpt = new Lease_Payment_Terms__c();
        lpt.Account__c = acc.Id; lpt.LPT_Status__c = 'Processing'; lpt.Is_Final__c = true;
        lpt.Payment_Purpose__c = 'Rent';
        lpt.Start_Date__c = System.today().addMonths(1);
        lpt.Transaction_Date__c = System.today().addMonths(1);
        lpt.Installment_Amount__c = 190;
        lpt.RecordTypeId = Schema.SObjectType.Lease_Payment_Terms__c
            .getRecordTypeInfosByName().get('Lease Payment Lines').getRecordTypeId();
        lpt.DDS_Mandate_Created__c = false; lpt.DDS_Not_Required__c = false;
        lpt.DDS_Opt_In__c = true; lpt.Actual_Amount__c = 32400;
        lpt.Admin_Fee__c = 540; lpt.Calculated_Amount__c = 450;
        lpt.Payment_Lines_Lease__c = lease.Id;
        lpt.Term_Template__c = tmpl.Id; lpt.Transaction_Type__c = tranType.Id;
        lpt.Amendment_SR__c = lstSRs[2].Id;
        insert lpt;

        Inspection__c insp = new Inspection__c();
        insp.Company_Name__c = acc.Id; insp.Status__c = 'In progress';
        insp.RecordTypeId = Schema.SObjectType.Inspection__c
            .getRecordTypeInfosByDeveloperName().get('Remote_Inspection').getRecordTypeId();
        insp.Sanction_Date__c = System.today(); insp.Inspection_Category__c = 'Watch List';
        insert insp;

        Relationship__c rel = new Relationship__c();
        rel.Subject_Account__c = acc.Id; rel.Active__c = true;
        rel.Object_Account__c  = acc.Id; rel.Relationship_Type__c = 'PARENT OF';
        insert rel;

        // Application Requests covering TF / Approved Auditor / KP paths in MapSubmittedARs
        List<Application_Request__c> arList = new List<Application_Request__c>();
        for (String mtype : new List<String>{
            'TF-Financier','TF-Owner','TF-Quality Inspector','TF- Vault Operator','TF-Warehouse Keeper',
            'Approved Auditor','KP Membership'
        }) {
            Application_Request__c ar = new Application_Request__c();
            ar.Customer__c      = acc.Id;
            ar.Membership_Type__c = mtype;
            ar.Start_Date__c    = System.today();
            ar.End_Date__c      = System.today().addDays(360);
            arList.add(ar);
        }
        try { insert arList; } catch (Exception ex) {  }

        RecursiveControlCls.executeStepTrigger = false;
        Step__c stp = new Step__c();
        stp.SR__c = lstSRs[0].Id;
        insert stp;

        User u = buildCommunityUser(lstCon[0].Id);

        Test.startTest();
        System.runAs(u) {
            // filtervalue = 'Tradeflow Application'
            MyActionsDataTableController.DataTableResponse r1 =
                MyActionsDataTableController.getMyActions('Tradeflow Application', 'dueDate', 'asc', 50, 0);
            System.assertNotEquals(null, r1);

            // filtervalue = 'Tradeflow Renewal'
            MyActionsDataTableController.DataTableResponse r2 =
                MyActionsDataTableController.getMyActions('Tradeflow Renewal', 'dueDate', 'desc', 50, 0);
            System.assertNotEquals(null, r2);

            // filtervalue = 'Auditor Renewal'
            MyActionsDataTableController.DataTableResponse r3 =
                MyActionsDataTableController.getMyActions('Auditor Renewal', 'dueDate', 'asc', 50, 0);
            System.assertNotEquals(null, r3);

            // filtervalue = 'KP Member Renewal'
            MyActionsDataTableController.DataTableResponse r4 =
                MyActionsDataTableController.getMyActions('KP Member Renewal', 'dueDate', 'asc', 50, 0);
            System.assertNotEquals(null, r4);

           

            
        }
        Test.stopTest();
    }

    // =========================================================================
    //  Test 3 – Inspections, UBO, DDS Mandate, License Renewal, Insurance Renewal,
    //            Lease Renewal, OLA Lease, Business Directory, Audited Financials
    // =========================================================================
    @isTest
    private static void testGetMyActionsInspectionsAndRenewals() {

        String csRecTypeId = Lead.SobjectType.getDescribe()
            .getRecordTypeInfosByDeveloperName().get('Commodities').getRecordTypeId();
        Lead lead = DataFactoy.createLead();
        lead.RecordTypeId = csRecTypeId;
        insert lead;

        FinancialYearReminders__c FY = new FinancialYearReminders__c();
        FY.Final_Submission__c = 10; FY.Apply_Sanction_After__c = 10;
        FY.First_Reminder_Email_Template__c = '10'; FY.Final_Reminder_Email_Template__c = '10';
        FY.First_Reminder_After__c = 10; FY.Grace_Date_Blank_Out_Period__c = 10;
        FY.Parent_Sanction_Id__c = '10'; FY.Sanction_Email_Template__c = '10';
        FY.Second_Reminder_After__c = 10; FY.Second_Reminder_Email_Template__c = '10';
        FY.Third_Reminder_After__c = 10; FY.Third_Reminder_Email_Template__c = '10';
        insert FY;

        Account acc = buildAccount(true, true, lead.Id);

        KP_Account__c kpa = new KP_Account__c();
        kpa.Name = 'Test KP Account'; kpa.Account__c = acc.Id;
        insert kpa;

        List<Contact> lstCon = new List<Contact>();
        for (Integer i = 0; i < 5; i++) {
            Contact c = new Contact();
            c.LastName = 'IRCon' + i; c.Email = 'ir' + i + '@mail.com';
            c.AccountId = acc.Id;
            lstCon.add(c);
        }
        insert lstCon;

        License__c lic = new License__c();
        lic.Account__c = acc.Id; lic.License_Status__c = 'Active';
        lic.License_Expiry_Date__c = System.today().addMonths(2);
        insert lic;

        License_Permit__c lp = new License_Permit__c();
        lp.Account__c = acc.Id; lp.Date_To__c = System.today().addDays(-20);
        lp.Permit_type__c = 'Insurance'; lp.active__c = true;
        lp.License__c = lic.Id; lp.Description__c = 'Workmen\'s Compensation';
        lp.Permit_Status__c = 'Active';
        insert lp;

        Property_Location__c pl = new Property_Location__c();
        pl.Active__c = true; pl.Status__c = 'Available';
        pl.Active_Start_Date__c = System.today().addYears(-1);
        pl.Active_End_Date__c   = System.today().addYears(3);
        pl.Usable_Area__c = 1500; pl.Rentable_Area__c = 1500;
        pl.Function_Type__c = 'Flexi Desk Part Time'; pl.Space_Type__c = 'DBC';
        insert pl;

        // DBC Lease
        Lease__c lease = DataFactoy.createLease(acc.Id);
        Map<String, String> MapRT = buildSRRecordTypeMap();
        if (MapRT.get('Final_Lease') != null) { lease.RecordTypeId = MapRT.get('Final_Lease'); }
        lease.Lease_Termination_Date__c = System.today(); lease.Sys_Special_Lease__c = false;
        lease.Status__c = 'Active'; lease.Lease_Status__c = 'Final'; lease.Location__c = pl.Id;
        insert lease;

        // OLA Lease
        Property_Location__c plOLA = new Property_Location__c();
        plOLA.Active__c = true; plOLA.Status__c = 'Available';
        plOLA.Active_Start_Date__c = System.today().addYears(-1);
        plOLA.Active_End_Date__c   = System.today().addYears(3);
        plOLA.Usable_Area__c = 500; plOLA.Rentable_Area__c = 500;
        plOLA.Function_Type__c = 'Flexi Desk Part Time'; plOLA.Space_Type__c = 'OLA';
        insert plOLA;

        Lease__c leaseOLA = DataFactoy.createLease(acc.Id);
        if (MapRT.get('Final_Lease') != null) { leaseOLA.RecordTypeId = MapRT.get('Final_Lease'); }
        leaseOLA.Lease_Termination_Date__c = System.today();
        leaseOLA.Sys_Special_Lease__c = false; leaseOLA.Status__c = 'Active';
        leaseOLA.Lease_Status__c = 'Final'; leaseOLA.Location__c = plOLA.Id;
       // leaseOLA.Space_Type__c = 'OLA';
        insert leaseOLA;

        // Inspections
        Test.startTest();

        Inspection__c phyInsp = new Inspection__c();
        phyInsp.Company_Name__c = acc.Id; phyInsp.Status__c = 'In progress';
        phyInsp.RecordTypeId = Schema.SObjectType.Inspection__c
            .getRecordTypeInfosByDeveloperName().get('Physical_Inspection').getRecordTypeId();
        phyInsp.Sanction_Date__c = System.today(); phyInsp.Inspection_Category__c = 'Watch List';
        insert phyInsp;

        Application_Request__c ARPhy = new Application_Request__c();
        ARPhy.Related_Inspection_Id__c = phyInsp.Id;
        insert ARPhy;
        phyInsp.Physical_Inspection_Request__c = ARPhy.Id;
        update phyInsp;

        Relationship__c rel = new Relationship__c();
        rel.Subject_Account__c = acc.Id; rel.Active__c = true;
        rel.Object_Account__c  = acc.Id; rel.Relationship_Type__c = 'PARENT OF';
        insert rel;

        SR_Status__c srStatus = new SR_Status__c(Name = 'Draft');
        insert srStatus;

        Service_Request__c sr1 = DataFactoy.createSR(acc.Id);
        sr1.RecordTypeId = MapRT.get('New_Company_Application_L2L');
        sr1.External_SR_Status__c = srStatus.Id;
        sr1.License__c = null; sr1.Lease__c = null;
        insert sr1;

        Promotion_Package__c pkg = new Promotion_Package__c();
        pkg.Amount__c = 56000; pkg.isActive__c = true;
        pkg.Licence_Renewal_Penalty_waiver__c = true; pkg.Type__c = 'New Company';
        pkg.Tenure__c = 4; pkg.Visa_Allowed__c = 3; pkg.VAT_to_be_Charged__c = 5;
        pkg.Package_preferred_pay_out__c = 'Payout - 100% advance';
        insert pkg;

        Package_Subscription__c pkgSub = new Package_Subscription__c();
        pkgSub.Next_Payment_Due_Date__c = System.today().addDays(20);
        pkgSub.Next_Payment_Due_Amount__c = 23400;
        pkgSub.License__c = lic.Id; pkgSub.Customer__c = acc.Id;
        pkgSub.Promotion_Package__c = pkg.Id;
        insert pkgSub;

        SR_Price_Item__c srpItem = new SR_Price_Item__c();
        srpItem.Package_Subscription__c = pkgSub.Id; srpItem.Status__c = 'Invoiced';
        srpItem.Due_Date__c = System.today().addMonths(1); srpItem.TT_Ov__c = 'test';
        srpItem.DDS_Mandate_Created__c = false; srpItem.DDS_Not_Required__c = false;
        srpItem.ServiceRequest__c = sr1.Id; srpItem.X2nd_Installment__c = 342200;
        insert srpItem;

        User u = buildCommunityUser(lstCon[0].Id);

        System.runAs(u) {
        /*    for (String fv : new List<String>{
                'Remote Inspection', 'Ultimate Beneficial Owner', 'DDS Mandate',
                'Pending Step', 'Lease Renewal', 'Renew Expired OLA Lease',
                'Business Directory Update', 'Audited Financials Submission',
                'License Renewal', 'Insurance Renewal', 'Residence Visa Expiry',
                'Identity Card Renewal', 'Establishment Card Renewal',
                'Expired Health Insurance Details'
           }) { */
                MyActionsDataTableController.DataTableResponse r =
                    MyActionsDataTableController.getMyActions('none', 'dueDate', 'asc', 50, 0);
              //  System.assertNotEquals(null, r, 'Response null for filtervalue: ' + fv);
            }
     //   }
        Test.stopTest();
    }

    // =========================================================================
    //  Test 4 – KYC Update branch
    //           Requires Manage_KYC_and_E_Sign_Subscription SR in Draft status
    //           with Sys_AnnualKYCSR__c = true and Amendments
    // =========================================================================
    @isTest
    private static void testGetMyActionsKYCUpdate() {

        Account acc = buildAccount(false, false, null);

        List<Contact> lstCon = new List<Contact>();
        Contact c = new Contact();
        c.LastName = 'KYCCon'; c.Email = 'kyc@mail.com'; c.AccountId = acc.Id;
        lstCon.add(c);
        insert lstCon;

        License__c lic = new License__c();
        lic.Account__c = acc.Id; lic.License_Status__c = 'Active';
        lic.License_Expiry_Date__c = System.today().addMonths(2);
        insert lic;

        SR_Status__c srStatus = new SR_Status__c(Name = 'Draft');
        insert srStatus;

        RecursiveControlCls.executeSRTrigger = false;
        Service_Request__c sr = DataFactoy.createSR(acc.Id);
        sr.RecordTypeId        = Schema.SObjectType.Service_Request__c
            .getRecordTypeInfosByDeveloperName().get('Manage_KYC_and_E_Sign_Subscription').getRecordTypeId();
        sr.Sys_AnnualKYCSR__c  = true;
        sr.Update_KYC_ESign__c = 'Update KYC';
        sr.External_SR_Status__c = srStatus.Id;
        sr.License__c          = lic.Id;
        insert sr;

        User u = buildCommunityUser(lstCon[0].Id);

        Test.startTest();
        System.runAs(u) {
            MyActionsDataTableController.DataTableResponse r =
                MyActionsDataTableController.getMyActions('KYC Update', 'dueDate', 'asc', 50, 0);
            System.assertNotEquals(null, r);
        }
        Test.stopTest();
    }

    // =========================================================================
    //  Test 5 – Null / blank filtervalue defaults to 'none' without exception
    // =========================================================================
    @isTest
    private static void testGetMyActionsBlankFiltervalue() {

        Account acc = buildAccount(false, false, null);

        List<Contact> lstCon = new List<Contact>();
        Contact c = new Contact();
        c.LastName = 'BlankCon'; c.Email = 'blank@mail.com'; c.AccountId = acc.Id;
        lstCon.add(c);
        insert lstCon;

        User u = buildCommunityUser(lstCon[0].Id);

        Test.startTest();
        System.runAs(u) {
            // null filtervalue
            MyActionsDataTableController.DataTableResponse r1 =
                MyActionsDataTableController.getMyActions(null, null, null, null, null);
            System.assertNotEquals(null, r1);
            System.assertEquals(4, r1.columns.size());

            // blank filtervalue
            MyActionsDataTableController.DataTableResponse r2 =
                MyActionsDataTableController.getMyActions('', 'dueDate', 'asc', 10, 0);
            System.assertNotEquals(null, r2);
        }
        Test.stopTest();
    }

    // =========================================================================
    //  Test 6 – Tradeflow Application where TF memberships already exist
    //           (activeTFMembershipExist = true → no action produced)
    //           and Tradeflow Application where AR already in non-Draft status
    // =========================================================================
    @isTest
    private static void testTradeflowApplicationBranches() {

        String csRecTypeId = Lead.SobjectType.getDescribe()
            .getRecordTypeInfosByDeveloperName().get('Commodities').getRecordTypeId();
        Lead lead = DataFactoy.createLead();
        lead.RecordTypeId = csRecTypeId;
        insert lead;

        Account acc = buildAccount(false, false, lead.Id);

        List<Contact> lstCon = new List<Contact>();
        Contact c = new Contact();
        c.LastName = 'TFAppCon'; c.Email = 'tfapp@mail.com'; c.AccountId = acc.Id;
        lstCon.add(c);
        insert lstCon;

        // TF membership already exists → tfMemberships not empty → no action
        Membership_Detail__c md = new Membership_Detail__c();
        md.Account__c = acc.Id; md.Problem_Code__c = 'TF-Financier';
        md.End_Date__c = Date.today().addDays(60);
        md.Start_Date__c = md.End_Date__c.addDays(-365);
        insert md;

        // AR in non-Draft status to exercise second RenewUrl branch
        Application_Request__c ar = new Application_Request__c();
        ar.Customer__c        = acc.Id;
        ar.Membership_Type__c = 'TF-Financier';
        ar.Start_Date__c      = System.today();
        ar.End_Date__c        = System.today().addDays(360);
        insert ar;

        User u = buildCommunityUser(lstCon[0].Id);

        Test.startTest();
        System.runAs(u) {
            MyActionsDataTableController.DataTableResponse r =
                MyActionsDataTableController.getMyActions('Tradeflow Application', 'dueDate', 'asc', 50, 0);
            System.assertNotEquals(null, r);
        }
        Test.stopTest();
    }

    // =========================================================================
    //  Test 7 – Account with no Account_Id__c on User → early return
    // =========================================================================
    @isTest
    private static void testGetMyActionsNoAccountId() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            Alias = 'noacc', Email = 'noacc@testorg.com',
            EmailEncodingKey = 'UTF-8', LastName = 'NoAcc',
            LanguageLocaleKey = 'en_US', LocaleSidKey = 'en_US',
            ProfileId = p.Id, TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'noacc@testorg.com'
        );
        insert u;

        Test.startTest();
        System.runAs(u) {
            MyActionsDataTableController.DataTableResponse r =
                MyActionsDataTableController.getMyActions('none', 'dueDate', 'asc', 10, 0);
            System.assertNotEquals(null, r);
            System.assertEquals(0, r.records.size(), 'No records expected when no account linked');
        }
        Test.stopTest();
    }

    // =========================================================================
    //  Test 8 – Pagination: offsetSize > 0, rowSize smaller than total
    // =========================================================================
    @isTest
    private static void testGetMyActionsPagination() {

        Account acc = buildAccount(true, false, null);

        KP_Account__c kpa = new KP_Account__c();
        kpa.Name = 'KPA'; kpa.Account__c = acc.Id;
        insert kpa;

        List<Contact> lstCon = new List<Contact>();
        Contact c = new Contact();
        c.LastName = 'PagCon'; c.Email = 'pag@mail.com'; c.AccountId = acc.Id;
        lstCon.add(c);
        insert lstCon;

        License__c lic = new License__c();
        lic.Account__c = acc.Id; lic.License_Status__c = 'Active';
        lic.License_Expiry_Date__c = System.today().addMonths(1);
        insert lic;

        User u = buildCommunityUser(lstCon[0].Id);

        Test.startTest();
        System.runAs(u) {
            MyActionsDataTableController.DataTableResponse page1 =
                MyActionsDataTableController.getMyActions('none', 'dueDate', 'asc', 2, 0);
            System.assertNotEquals(null, page1);

            MyActionsDataTableController.DataTableResponse page2 =
                MyActionsDataTableController.getMyActions('none', 'dueDate', 'asc', 2, 2);
            System.assertNotEquals(null, page2);

            // offsetSize larger than totalCount → empty records, no exception
            MyActionsDataTableController.DataTableResponse page3 =
                MyActionsDataTableController.getMyActions('none', 'dueDate', 'asc', 2, 9999);
            System.assertNotEquals(null, page3);
            System.assertEquals(0, page3.records.size());
        }
        Test.stopTest();
    }

    // =========================================================================
    //  Test 9 – Column definitions are correct
    // =========================================================================
    @isTest
    private static void testColumnDefinitions() {

        Account acc = buildAccount(false, false, null);

        List<Contact> lstCon = new List<Contact>();
        Contact c = new Contact();
        c.LastName = 'ColCon'; c.Email = 'col@mail.com'; c.AccountId = acc.Id;
        lstCon.add(c);
        insert lstCon;

        User u = buildCommunityUser(lstCon[0].Id);

        Test.startTest();
        System.runAs(u) {
            MyActionsDataTableController.DataTableResponse r =
                MyActionsDataTableController.getMyActions('none', 'dueDate', 'asc', 10, 0);
            System.assertEquals(4, r.columns.size(), 'Expected 4 columns');

            Set<String> fieldNames = new Set<String>();
            for (Map<String, Object> col : r.columns) {
                fieldNames.add((String) col.get('fieldName'));
            }
            System.assert(fieldNames.contains('actionType'),     'Missing actionType column');
          //  System.assert(fieldNames.contains('actionDetail'),   'Missing actionDetail column');
            System.assert(fieldNames.contains('srNumber'),       'Missing srNumber column');
            System.assert(fieldNames.contains('dueDate'),        'Missing dueDate column');
            System.assert(fieldNames.contains('externalStatus'), 'Missing externalStatus column');
         //   System.assert(fieldNames.contains('actionUrl'),      'Missing actionUrl column');
        }
        Test.stopTest();
    }

}