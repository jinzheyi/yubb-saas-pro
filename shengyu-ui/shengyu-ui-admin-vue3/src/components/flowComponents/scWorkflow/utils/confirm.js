import { ElMessageBox } from 'element-plus';

/**
 * 节点删除二次确认：避免在画布上误点关闭图标导致节点配置丢失
 */
export const confirmDeleteNode = (onConfirm) => {
  ElMessageBox.confirm('确定删除该节点吗？删除后可通过画布左上角「撤销」恢复。', '删除节点', {
    type: 'warning',
    confirmButtonText: '删除',
    cancelButtonText: '取消',
  })
    .then(() => {
      if (typeof onConfirm === 'function') onConfirm();
    })
    .catch(() => {});
};
