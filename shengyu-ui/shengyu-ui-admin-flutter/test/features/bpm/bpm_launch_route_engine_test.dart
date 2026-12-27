import 'package:flutter_test/flutter_test.dart';
import 'package:shengyu_ui_admin_im/features/bpm/domain/bpm_launch_route_engine.dart';

void main() {
  test('BpmLaunchRouteEngine walks condition branches and resolves node assignees', () {
    final processModel = <String, dynamic>{
      'nodeConfig': {
        'nodeKey': 'start',
        'nodeName': '发起人',
        'type': 0,
        'childNode': {
          'nodeKey': 'cond_router',
          'nodeName': '金额路由',
          'conditionNodes': [
            {
              'nodeKey': 'branch_small',
              'nodeName': '普通审批',
              'childNode': {
                'nodeKey': 'approve_leader',
                'nodeName': '部门主管',
                'type': 1,
                'setType': 1,
                'nodeAssigneeList': [
                  {'id': '101', 'name': '王主管'},
                ],
              },
            },
            {
              'nodeKey': 'branch_large',
              'nodeName': '大额审批',
              'childNode': {
                'nodeKey': 'approve_cfo',
                'nodeName': '财务总监',
                'type': 1,
                'setType': 4,
                'nodeAssigneeList': [],
              },
            },
          ],
          'childNode': {
            'nodeKey': 'cc_hr',
            'nodeName': '抄送人事',
            'type': 2,
            'nodeAssigneeList': [
              {'userId': '202', 'nickname': 'HR小陈'},
            ],
          },
        },
      },
    };

    final nodesDefault = BpmLaunchRouteEngine.buildTimeline(
      rootNode: processModel['nodeConfig'] as Map<String, dynamic>,
      selectedConditionKeys: const {},
      userPickedAssignees: const {},
    );
    expect(nodesDefault.map((n) => n.nodeKey), ['cond_router', 'approve_leader', 'cc_hr']);
    expect(nodesDefault[1].assigneeConfig?.assignees.single.name, '王主管');

    final nodesLarge = BpmLaunchRouteEngine.buildTimeline(
      rootNode: processModel['nodeConfig'] as Map<String, dynamic>,
      selectedConditionKeys: const {'cond_router': 'branch_large'},
      userPickedAssignees: const {
        'approve_cfo': [BpmLaunchPerson(id: '303', name: '赵总')],
      },
    );
    expect(nodesLarge.map((n) => n.nodeKey), ['cond_router', 'approve_cfo', 'cc_hr']);
    expect(nodesLarge[1].assigneeConfig?.assignees.single.name, '赵总');
  });
}
