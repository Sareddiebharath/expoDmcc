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
	@TestSetup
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
    }
}