import {
  OPERATION_GUIDE_VERSION,
  OperationGuideProgram
} from '../../domain/OperationGuide';

/** 当前观察域内的三步轻提示。它们只随真实动作前进，绝不携带重置航迹或深度的命令。 */
export const OPERATION_GUIDE: OperationGuideProgram = {
  version: OPERATION_GUIDE_VERSION,
  id: 'journey.operation-guide.v1',
  steps: [
    { id: 'orbit', instruction: '轻轻横向拖动，环视眼前' },
    { id: 'descend', instruction: '轻轻向下拖动，感受深度方向' },
    { id: 'focus', instruction: '触碰眼前生命，开始观察' }
  ]
};
