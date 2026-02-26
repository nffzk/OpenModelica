/*
 * This file is part of OpenModelica.
 *
 * Copyright (c) 1998-2014, Open Source Modelica Consortium (OSMC),
 * c/o Linköpings universitet, Department of Computer and Information Science,
 * SE-58183 Linköping, Sweden.
 *
 * All rights reserved.
 *
 * THIS PROGRAM IS PROVIDED UNDER THE TERMS OF GPL VERSION 3 LICENSE OR
 * THIS OSMC PUBLIC LICENSE (OSMC-PL) VERSION 1.2.
 * ANY USE, REPRODUCTION OR DISTRIBUTION OF THIS PROGRAM CONSTITUTES
 * RECIPIENT'S ACCEPTANCE OF THE OSMC PUBLIC LICENSE OR THE GPL VERSION 3,
 * ACCORDING TO RECIPIENTS CHOICE.
 *
 * The OpenModelica software and the Open Source Modelica
 * Consortium (OSMC) Public License (OSMC-PL) are obtained
 * from OSMC, either from the above address,
 * from the URLs: http://www.ida.liu.se/projects/OpenModelica or
 * http://www.openmodelica.org, and in the OpenModelica distribution.
 * GNU version 3 is obtained from: http://www.gnu.org/copyleft/gpl.html.
 *
 * This program is distributed WITHOUT ANY WARRANTY; without
 * even the implied warranty of  MERCHANTABILITY or FITNESS
 * FOR A PARTICULAR PURPOSE, EXCEPT AS EXPRESSLY SET FORTH
 * IN THE BY RECIPIENT SELECTED SUBSIDIARY LICENSE CONDITIONS OF OSMC-PL.
 *
 * See the full OSMC Public License conditions for more details.
 *
 */

encapsulated package Error
"
  file:        Error.mo
  package:     Error
  description: Error handling


  This file contains the Error handling for the Compiler. The following steps
  are used to add a new error message:

    1) Add a new ErrorID constant below with an unique id.

    2) Add a new entry in the errorTable. Each entry is a tuple consisting of
       the ErrorID, a MessageType, a Severity and a message string. See the
       MessageType and Severity uniontypes below for more information about
       them.

      The message string is the error message that should be displayed, which
      may contain directives to insert tokens given when the message is used.
      These directives are:

        %s: Inserts the next token in the list.
        %n: Inserts token number n in the list, where n is a number from 1 to 9.

      Note that these two directives do not affect each other. I.e. %s will move
      to the next token in the list regardless of any positional directives, and
      %1 will always point to the first token regardless of any %s before it.
      An example:

        Message: '%2: This is a %s of %2 %s and %1'
        Tokens: {'test', 'error', 'directives', 'messages'}
        Result: 'error: This is a test of error messages and directives'

    3) Use the new error message by calling addSourceMessage or addMessage with
       it's ErrorID.
"

public import ErrorTypes;
public import Gettext;

protected

import ErrorExt;
import Flags;
import Global;
import System;
import Testsuite;
import Util;

public constant ErrorTypes.Message LOOKUP_ERROR = ErrorTypes.MESSAGE(3, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类%s在作用域%s中未找到。"));
public constant ErrorTypes.Message LOOKUP_ERROR_COMPNAME = ErrorTypes.MESSAGE(4, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类%s在作用域%s中未找到，在实例化%s。"));
public constant ErrorTypes.Message LOOKUP_VARIABLE_ERROR = ErrorTypes.MESSAGE(5, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("未找到变量%s在作用域%s中。"));
public constant ErrorTypes.Message ASSIGN_CONSTANT_ERROR = ErrorTypes.MESSAGE(6, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("尝试给常量组件赋值：%s := %s"));
public constant ErrorTypes.Message ASSIGN_PARAM_ERROR = ErrorTypes.MESSAGE(7, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("尝试给参数组件赋值：%s := %s"));
public constant ErrorTypes.Message ASSIGN_READONLY_ERROR = ErrorTypes.MESSAGE(8, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("尝试赋值%s给组件%s。"));
public constant ErrorTypes.Message ASSIGN_TYPE_MISMATCH_ERROR = ErrorTypes.MESSAGE(9, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("赋值语句%s := %s存在类型不匹配，该语句属于关联结构 %s := %s。"));
public constant ErrorTypes.Message IF_CONDITION_TYPE_ERROR = ErrorTypes.MESSAGE(10, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("条件表达式'%s'存在类型错误。期望布尔类型，实际得到类型%s。"));
public constant ErrorTypes.Message FOR_EXPRESSION_TYPE_ERROR = ErrorTypes.MESSAGE(11, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("迭代范围'%s'存在类型错误。期望数组类型，实际得到类型%s。"));
public constant ErrorTypes.Message WHEN_CONDITION_TYPE_ERROR = ErrorTypes.MESSAGE(12, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("when条件语句'%s'存在类型错误。期望布尔标量或向量，实际得到类型%s。"));
public constant ErrorTypes.Message WHILE_CONDITION_TYPE_ERROR = ErrorTypes.MESSAGE(13, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("while条件语句'%s'存在类型错误。期望布尔类型，实际得到类型%s。"));
public constant ErrorTypes.Message END_ILLEGAL_USE_ERROR = ErrorTypes.MESSAGE(14, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("‘end’不能在数组下标之外使用。"));
public constant ErrorTypes.Message DIVISION_BY_ZERO = ErrorTypes.MESSAGE(15, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("除以零：%s / %s"));
public constant ErrorTypes.Message MODULO_BY_ZERO = ErrorTypes.MESSAGE(16, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("模运算除以零：mod(%s,%s)。"));
public constant ErrorTypes.Message REM_ARG_ZERO = ErrorTypes.MESSAGE(17, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("函数rem(%s,%s)中的第二个参数为零。"));
public constant ErrorTypes.Message SCRIPT_READ_SIM_RES_ERROR = ErrorTypes.MESSAGE(18, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("读取仿真结果错误。"));
public constant ErrorTypes.Message EXTENDS_LOOP = ErrorTypes.MESSAGE(19, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("继承%s导致实例化循环。"));
public constant ErrorTypes.Message LOAD_MODEL_ERROR = ErrorTypes.MESSAGE(20, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类%s未找到。"));
public constant ErrorTypes.Message WRITING_FILE_ERROR = ErrorTypes.MESSAGE(21, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("写入文件%s错误。"));
public constant ErrorTypes.Message SIMULATOR_BUILD_ERROR = ErrorTypes.MESSAGE(22, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("仿真器构建失败。构建日志：%s"));
public constant ErrorTypes.Message DIMENSION_NOT_KNOWN = ErrorTypes.MESSAGE(23, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("维度必须是参数或常量表达式（在%s中）。"));
public constant ErrorTypes.Message UNBOUND_VALUE = ErrorTypes.MESSAGE(24, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("变量%s没有值。"));
public constant ErrorTypes.Message NEGATIVE_SQRT = ErrorTypes.MESSAGE(25, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("sqrt函数的参数为负值。"));
public constant ErrorTypes.Message NO_CONSTANT_BINDING = ErrorTypes.MESSAGE(26, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("变量%s无常量值,作用域%s中。"));
public constant ErrorTypes.Message TYPE_NOT_FROM_PREDEFINED = ErrorTypes.MESSAGE(27, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("在类%s中，类特化‘type’只能从预定义类型派生。"));
public constant ErrorTypes.Message INCOMPATIBLE_CONNECTOR_VARIABILITY = ErrorTypes.MESSAGE(28, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无法将%s%s连接到非常量/参数%s。"));
public constant ErrorTypes.Message INVALID_CONNECTOR_PREFIXES = ErrorTypes.MESSAGE(29, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("连接器元素%s不能同时为%s和%s。"));
public constant ErrorTypes.Message INVALID_COMPLEX_CONNECTOR_VARIABILITY = ErrorTypes.MESSAGE(30, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s是复合连接器元素，不能声明为%s。"));
public constant ErrorTypes.Message DIFFERENT_NO_EQUATION_IF_BRANCHES = ErrorTypes.MESSAGE(31, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("if方程的分支中方程数量不同：%s"));
public constant ErrorTypes.Message UNDERDET_EQN_SYSTEM = ErrorTypes.MESSAGE(32, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("方程数量不足，系统欠定。该模型包含%s个方程和%s个变量。"));
public constant ErrorTypes.Message OVERDET_EQN_SYSTEM = ErrorTypes.MESSAGE(33, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("方程太多，系统过定。模型有%s个方程和%s个变量。"));
public constant ErrorTypes.Message STRUCT_SINGULAR_SYSTEM = ErrorTypes.MESSAGE(34, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("模型结构奇异，排序方程时发现错误\n%s\n变量为\n%s"));
public constant ErrorTypes.Message UNSUPPORTED_LANGUAGE_FEATURE = ErrorTypes.MESSAGE(35, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("不支持的语言特性：%s。"));
public constant ErrorTypes.Message NON_EXISTING_DERIVATIVE = ErrorTypes.MESSAGE(36, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("Derivative of expression \"%s\" w.r.t. \"%s\" is non-existent."));
public constant ErrorTypes.Message NO_CLASSES_LOADED = ErrorTypes.MESSAGE(37, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("未加载任何类。"));
public constant ErrorTypes.Message INST_PARTIAL_CLASS = ErrorTypes.MESSAGE(38, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("实例化部分类%s是非法的。"));
public constant ErrorTypes.Message LOOKUP_BASECLASS_ERROR = ErrorTypes.MESSAGE(39, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("在作用域%s中未找到基类%s。"));
public constant ErrorTypes.Message INVALID_REDECLARE_AS = ErrorTypes.MESSAGE(40, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("将%s%s重新声明为%s无效。"));
public constant ErrorTypes.Message REDECLARE_NON_REPLACEABLE = ErrorTypes.MESSAGE(41, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("使用新类型进行重新声明是，要求'%s'必须可替换。"));
public constant ErrorTypes.Message COMPONENT_INPUT_OUTPUT_MISMATCH = ErrorTypes.MESSAGE(42, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("当有变量%s被声明为%s类型时，组件被声明为%s类型。"));
public constant ErrorTypes.Message ARRAY_DIMENSION_MISMATCH = ErrorTypes.MESSAGE(43, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("数组维度不匹配，表达式%s的类型为%s，期望数组维度为[%s]。"));
public constant ErrorTypes.Message ARRAY_DIMENSION_INTEGER = ErrorTypes.MESSAGE(44, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类型为%s的对象%s中，数组维度必须是整数表达式。"));
public constant ErrorTypes.Message EQUATION_TYPE_MISMATCH_ERROR = ErrorTypes.MESSAGE(45, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类型为%s的方程%s中存在类型不匹配，。"));
public constant ErrorTypes.Message INST_ARRAY_EQ_UNKNOWN_SIZE = ErrorTypes.MESSAGE(46, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("数组方程在%s中的大小未知。"));
public constant ErrorTypes.Message TUPLE_ASSIGN_FUNCALL_ONLY = ErrorTypes.MESSAGE(47, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("仅当右侧为函数调用是，才允许使用元组赋值（涉及对象：%s）。"));
public constant ErrorTypes.Message INVALID_CONNECTOR_TYPE = ErrorTypes.MESSAGE(48, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s不是有效的连接器。"));
public constant ErrorTypes.Message EXPANDABLE_NON_EXPANDABLE_CONNECTION = ErrorTypes.MESSAGE(49, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无法将可扩展连接器%s与不可扩展连接器%s连接。"));
public constant ErrorTypes.Message UNDECLARED_CONNECTION = ErrorTypes.MESSAGE(50, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无法连接未声明的连接器%s与%s。其中至少有一个必须声明。"));
public constant ErrorTypes.Message CONNECT_PREFIX_MISMATCH = ErrorTypes.MESSAGE(51, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无法将%s的%s组件连接至非%s类型的%s组件。"));
public constant ErrorTypes.Message INVALID_CONNECTOR_VARIABLE = ErrorTypes.MESSAGE(52, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("变量%s和%s的类型\n在连接方程中不一致。"));
public constant ErrorTypes.Message TYPE_ERROR = ErrorTypes.MESSAGE(53, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s的类型错误，期望类型为%s。"));
public constant ErrorTypes.Message MODIFY_PROTECTED = ErrorTypes.MESSAGE(54, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("不允许修改或重新声明受保护元素。\n  元素：%s，修改：%s。"));
public constant ErrorTypes.Message INVALID_TUPLE_CONTENT = ErrorTypes.MESSAGE(55, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("元组%s必须仅包含组件引用。"));
public constant ErrorTypes.Message MISSING_REDECLARE_IN_CLASS_MOD = ErrorTypes.MESSAGE(56, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("尝试重新声明类%s时缺少redeclare关键字。"));
public constant ErrorTypes.Message IMPORT_SEVERAL_NAMES = ErrorTypes.MESSAGE(57, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s在多个非限定导入语句中被找到。"));
public constant ErrorTypes.Message LOOKUP_TYPE_FOUND_COMP = ErrorTypes.MESSAGE(58, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("查找类型%s时发现同名组件。"));
public constant ErrorTypes.Message INHERITED_EXTENDS = ErrorTypes.MESSAGE(59, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("基类名称%s在一个或多个基类中被找到："));
public constant ErrorTypes.Message EXTEND_THROUGH_COMPONENT = ErrorTypes.MESSAGE(60, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("部件%s不是类类型,在基类名称%s中。"));
public constant ErrorTypes.Message PROTECTED_ACCESS = ErrorTypes.MESSAGE(61, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("非法访问受保护元素%s。"));
public constant ErrorTypes.Message ILLEGAL_MODIFICATION = ErrorTypes.MESSAGE(62, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("非法修改%s（属于%s）。"));
public constant ErrorTypes.Message INTERNAL_ERROR = ErrorTypes.MESSAGE(63, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("内部错误：%s"));
public constant ErrorTypes.Message TYPE_MISMATCH_ARRAY_EXP = ErrorTypes.MESSAGE(64, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("组件%s的数组表达式类型不匹配。%s的类型为%s，而元素%s的类型为%s。"));
public constant ErrorTypes.Message TYPE_MISMATCH_MATRIX_EXP = ErrorTypes.MESSAGE(65, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("组件%s的矩阵行类型不匹配。%s是矩阵%s的一行，而矩阵其余部分的类型为%s。"));
public constant ErrorTypes.Message MATRIX_EXP_ROW_SIZE = ErrorTypes.MESSAGE(66, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("组件%s的矩阵表达式中行长度不兼容问题。%s是长度为%s的行，矩阵其余行的长度为%s。"));
public constant ErrorTypes.Message OPERAND_BUILTIN_TYPE = ErrorTypes.MESSAGE(67, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s的操作数，组件%s中，必须是%s中的内置类型。"));
public constant ErrorTypes.Message WRONG_TYPE_OR_NO_OF_ARGS = ErrorTypes.MESSAGE(68, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("函数%s的参数类型错误或参数个数不符，组件%s中。"));
public constant ErrorTypes.Message DIFFERENT_DIM_SIZE_IN_ARGUMENTS = ErrorTypes.MESSAGE(69, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("函数%s的参数维度大小不一致，组件%s中。"));
public constant ErrorTypes.Message LOOKUP_IMPORT_ERROR = ErrorTypes.MESSAGE(70, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("未找到导入项%s，在作用域%s中。"));
public constant ErrorTypes.Message LOOKUP_SHADOWING = ErrorTypes.MESSAGE(71, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("导入项%s被局部元素遮蔽。"));
public constant ErrorTypes.Message ARGUMENT_MUST_BE_INTEGER = ErrorTypes.MESSAGE(72, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s参数传递给%s（在组件%s中）时必须是整数表达式。"));
public constant ErrorTypes.Message ARGUMENT_MUST_BE_DISCRETE_VAR = ErrorTypes.MESSAGE(73, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s参数传递给%s（在组件%s中）时必须是离散变量。"));
public constant ErrorTypes.Message TYPE_MUST_BE_SIMPLE = ErrorTypes.MESSAGE(74, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s的类型(在组件%s中)必须是简单类型。"));
public constant ErrorTypes.Message ARGUMENT_MUST_BE_VARIABLE = ErrorTypes.MESSAGE(75, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s参数传递给%s（在组件%s中）时必须是变量。。"));
public constant ErrorTypes.Message NO_MATCHING_FUNCTION_FOUND = ErrorTypes.MESSAGE(76, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("未找到与%s(在组件%s中)匹配的函数\n候选函数为%s"));
public constant ErrorTypes.Message NO_MATCHING_FUNCTION_FOUND_NO_CANDIDATE = ErrorTypes.MESSAGE(77, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("未找到与%s匹配的函数。"));
public constant ErrorTypes.Message FUNCTION_COMPS_MUST_HAVE_DIRECTION = ErrorTypes.MESSAGE(78, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("函数中的组件%s既不是输入也不是输出。"));
public constant ErrorTypes.Message FUNCTION_SLOT_ALREADY_FILLED = ErrorTypes.MESSAGE(79, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("槽位%s已被占用,组件%s的函数调用中。"));
public constant ErrorTypes.Message NO_SUCH_PARAMETER = ErrorTypes.MESSAGE(80, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("函数%s没有名为%s的参数。"));
public constant ErrorTypes.Message CONSTANT_OR_PARAM_WITH_NONCONST_BINDING = ErrorTypes.MESSAGE(81, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s是常量或参数，但其初始值设定项%s不是常量。"));
public constant ErrorTypes.Message WRONG_DIMENSION_TYPE = ErrorTypes.MESSAGE(82, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("下标%s的类型%s不是Integer、Boolean或枚举的子类型。"));
public constant ErrorTypes.Message TYPE_MISMATCH_IF_EXP = ErrorTypes.MESSAGE(83, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("组件%s的if表达式中存在类型不匹配。真值分支：%s的类型为%s，假值分支：%s的类型为%s。"));
public constant ErrorTypes.Message UNRESOLVABLE_TYPE = ErrorTypes.MESSAGE(84, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无法解析表达式%s的类型。其操作数的类型为%s,在组件%s中。"));
public constant ErrorTypes.Message INCOMPATIBLE_TYPES = ErrorTypes.MESSAGE(85, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("运算%s（在组件%s中）的参数类型不兼容，左侧类型：%s，右侧类型：%s"));
public constant ErrorTypes.Message NON_ENCAPSULATED_CLASS_ACCESS = ErrorTypes.MESSAGE(86, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类%s未满足包的相关要求。因此查找范围仅限于封装元素，但%s并未被封装。"));
public constant ErrorTypes.Message INHERIT_BASIC_WITH_COMPS = ErrorTypes.MESSAGE(87, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类%s继承了内置类型，但包含了组件。"));
public constant ErrorTypes.Message MODIFIER_TYPE_MISMATCH_ERROR = ErrorTypes.MESSAGE(88, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("组件%s的修饰符中存在类型不匹配，期望类型%s，实际得到修饰符%s，类型为%s。"));
public constant ErrorTypes.Message ERROR_FLATTENING = ErrorTypes.MESSAGE(89, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("展平模型%s时发生错误"));
public constant ErrorTypes.Message DUPLICATE_ELEMENTS_NOT_IDENTICAL = ErrorTypes.MESSAGE(90, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("重复元素（因继承元素导致）不完全一致：\n  第一个元素：%s\n  第二个元素：%s"));
public constant ErrorTypes.Message PACKAGE_VARIABLE_NOT_CONSTANT = ErrorTypes.MESSAGE(91, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("包%s中的变量%s不是常量。"));
public constant ErrorTypes.Message RECURSIVE_DEFINITION = ErrorTypes.MESSAGE(92, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("元素%s的声明导致类%s出现递归定义。"));
public constant ErrorTypes.Message NOT_ARRAY_TYPE_IN_FOR_STATEMENT = ErrorTypes.MESSAGE(93, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("for语句中的表达式%s必须是数组类型。"));
public constant ErrorTypes.Message NON_CLASS_IN_COMP_FUNC_NAME = ErrorTypes.MESSAGE(94, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("通过组件查找函数时发现非类%s。唯一有效的形式是c1..cN.C1..CN.f，其中c1..cN是标量组件，C1..CN是类。"));
public constant ErrorTypes.Message DIFFERENT_VARIABLES_SOLVED_IN_ELSEWHEN = ErrorTypes.MESSAGE(95, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("elsewhen子句中必须求解与when子句中相同的变量。"));
public constant ErrorTypes.Message CLASS_IN_COMPOSITE_COMP_NAME = ErrorTypes.MESSAGE(96, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("找到类%s，在查找复合组件名称'%s'时，但预期应为组件。"));
public constant ErrorTypes.Message MODIFIER_DECLARATION_TYPE_MISMATCH_ERROR = ErrorTypes.MESSAGE(97, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("组件%s的修饰符类型不匹配，声明类型%s，实际得到修饰符%s的类型为%s。"));
public constant ErrorTypes.Message ASSERT_CONSTANT_FALSE_ERROR = ErrorTypes.MESSAGE(98, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("翻译期间触发断言：%s。"));
public constant ErrorTypes.Message ARRAY_INDEX_OUT_OF_BOUNDS = ErrorTypes.MESSAGE(99, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("下标“%s”，在维度%s（大小 = %s）中%s超出范围。"));
public constant ErrorTypes.Message COMPONENT_CONDITION_VARIABILITY = ErrorTypes.MESSAGE(100, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("组件条件必须是参数或常量表达式（在%s中）。"));
public constant ErrorTypes.Message FOUND_CLASS_NAME_VIA_COMPONENT = ErrorTypes.MESSAGE(101, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类名'%s'通过组件查找得到，此方式仅允许访问组件名和函数调用名。"));
public constant ErrorTypes.Message FOUND_FUNC_NAME_VIA_COMP_NONCALL = ErrorTypes.MESSAGE(102, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("通过组件查找名称找到函数%s，但此操作仅在名称用作函数调用时有效。"));
public constant ErrorTypes.Message DUPLICATE_MODIFICATIONS = ErrorTypes.MESSAGE(103, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("对元素%s（在%s上）进行了重复修改。"));
public constant ErrorTypes.Message ILLEGAL_SUBSCRIPT = ErrorTypes.MESSAGE(104, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("非法下标%s，用于维度%s，位于组件%s中。"));
public constant ErrorTypes.Message ILLEGAL_EQUATION_TYPE = ErrorTypes.MESSAGE(105, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("方程%s中的类型非法，方程中仅允许内置类型（Real、String、Integer、Boolean或枚举）或记录类型。"));
public constant ErrorTypes.Message EVAL_LOOP_LIMIT_REACHED = ErrorTypes.MESSAGE(106, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("执行过程中超出了循环迭代限制（%s）。"));
public constant ErrorTypes.Message LOOKUP_IN_PARTIAL_CLASS = ErrorTypes.MESSAGE(107, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s是部分类，部分类中不允许名称查找。"));
public constant ErrorTypes.Message MISSING_INNER_PREFIX = ErrorTypes.MESSAGE(108, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("未找到与组件%s（声明为'%s'的）对应的'inner'声明。\n  现有的'inner'组件为：\n    %s\n  请检查是否拼写错误了'outer'组件的名称。\n  请在顶级作用域中声明一个同名的'inner'组件。\n  继续执行展平处理，仅考虑'outer'组件声明。"));
public constant ErrorTypes.Message NON_PARAMETER_ITERATOR_RANGE = ErrorTypes.MESSAGE(109, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("迭代范围%s不是常量或参数表达式。"));
public constant ErrorTypes.Message IMPLICIT_ITERATOR_NOT_FOUND_IN_LOOP_BODY = ErrorTypes.MESSAGE(110, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("隐式for迭代器的标识符%s必须作为数组下标出现在循环体中。"));
public constant ErrorTypes.Message CONNECTOR_NON_PARAMETER_SUBSCRIPT = ErrorTypes.MESSAGE(111, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("连接器'%s'具有非常数参数下标'%s'。"));
public constant ErrorTypes.Message LOOKUP_CLASS_VIA_COMP_COMP = ErrorTypes.MESSAGE(112, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("通过组件非法访问了类'%s'，查找'%s'时。"));
public constant ErrorTypes.Message SUBSCRIPTED_FUNCTION_CALL = ErrorTypes.MESSAGE(113, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("函数调用%s包含下标。"));
public constant ErrorTypes.Message IF_EQUATION_UNBALANCED = ErrorTypes.MESSAGE(114, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("在方程%s中。条件非参数表达式的if方程，其每个分支必须包含相同数量的方程，每个分支的方程数量均为%s。"));
public constant ErrorTypes.Message IF_EQUATION_MISSING_ELSE = ErrorTypes.MESSAGE(115, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("具有非常数参数条件的if方程缺少else子句。"));
public constant ErrorTypes.Message CONNECT_IN_IF = ErrorTypes.MESSAGE(116, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("connect不能用于具有非参数条件的if方程内部（发现connect(%s, %s)）。"));
public constant ErrorTypes.Message CONNECT_IN_WHEN = ErrorTypes.MESSAGE(117, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("connect不能用于when方程内部（发现connect(%s, %s)）。"));
public constant ErrorTypes.Message CONNECT_INCOMPATIBLE_TYPES = ErrorTypes.MESSAGE(118, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("connect语句中的组件不兼容：connect(%s, %s)\n- %s具有组件%s\n- %s具有组件%s"));
public constant ErrorTypes.Message CONNECT_OUTER_OUTER = ErrorTypes.MESSAGE(119, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("在语句connect(%s, %s)中连接两个outer连接器是非法的。"));
public constant ErrorTypes.Message CONNECTOR_ARRAY_NONCONSTANT = ErrorTypes.MESSAGE(120, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("在语句%s中，下标%s不是参数或常量。"));
public constant ErrorTypes.Message CONNECTOR_ARRAY_DIFFERENT = ErrorTypes.MESSAGE(121, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("方程connect(%s, %s)中的维度不匹配，%s != %s。"));
public constant ErrorTypes.Message MODIFIER_NON_ARRAY_TYPE_WARNING = ErrorTypes.MESSAGE(122, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("对数组组件进行了非数组修改'%s'，可能是由于缺少'each'关键字。"));
public constant ErrorTypes.Message BUILTIN_VECTOR_INVALID_DIMENSIONS = ErrorTypes.MESSAGE(123, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("在作用域%s的组件%s中：维度%s（在%s中）无效，最多只能有一个维度的大小大于1。"));
public constant ErrorTypes.Message UNROLL_LOOP_CONTAINING_WHEN = ErrorTypes.MESSAGE(124, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无法展开包含when语句或方程的for循环：%s。"));
public constant ErrorTypes.Message CIRCULAR_PARAM = ErrorTypes.MESSAGE(125, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("变量'%s'存在循环依赖，且其可变性为%s。"));
public constant ErrorTypes.Message NESTED_WHEN = ErrorTypes.MESSAGE(126, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("不允许嵌套when语句。"));
public constant ErrorTypes.Message INVALID_ENUM_LITERAL = ErrorTypes.MESSAGE(127, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("将保留属性名%s用作枚举常量的用法无效。"));
public constant ErrorTypes.Message UNEXPECTED_FUNCTION_INPUTS_WARNING = ErrorTypes.MESSAGE(128, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("函数%s没有预期的输入。预期的输入为%s。"));
public constant ErrorTypes.Message DUPLICATE_CLASSES_NOT_EQUIVALENT = ErrorTypes.MESSAGE(129, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("重复的类定义（因继承导致）不完全等价，第一个定义为：%s，第二个定义为：%s。"));
public constant ErrorTypes.Message HIGHER_VARIABILITY_BINDING = ErrorTypes.MESSAGE(130, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("组件%s（在可变性为%s中），其绑定了可变性更高的%s，可变性为%s。"));
public constant ErrorTypes.Message IF_EQUATION_WARNING = ErrorTypes.MESSAGE(131, ErrorTypes.SYMBOLIC(), ErrorTypes.WARNING(),
  Gettext.gettext("if方程仅部分受支持。忽略%s。"));
public constant ErrorTypes.Message IF_EQUATION_UNBALANCED_2 = ErrorTypes.MESSAGE(132, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("条件不是参数表达式的if方程必须在每个分支中具有相同数量的方程，每个分支的方程数量为%s：\n%s"));
public constant ErrorTypes.Message EQUATION_GENERIC_FAILURE = ErrorTypes.MESSAGE(133, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("实例化方程%s失败。"));
public constant ErrorTypes.Message INST_PARTIAL_CLASS_CHECK_MODEL_WARNING = ErrorTypes.MESSAGE(134, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("在checkModel期间强制完全实例化部分类%s。"));
public constant ErrorTypes.Message VARIABLE_BINDING_TYPE_MISMATCH = ErrorTypes.MESSAGE(135, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("绑定%s 存在类型不匹配，期望类型为%s的子类型，实际得到类型%s。"));
public constant ErrorTypes.Message COMPONENT_NAME_SAME_AS_TYPE_NAME = ErrorTypes.MESSAGE(136, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("组件%s与其类型%s同名，可能导致查找错误。"));
public constant ErrorTypes.Message CONDITIONAL_EXP_WITHOUT_VALUE = ErrorTypes.MESSAGE(137, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("条件表达式%s无法求值。"));
public constant ErrorTypes.Message INCOMPATIBLE_IMPLICIT_RANGES = ErrorTypes.MESSAGE(138, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("推导隐式迭代范围时，维度%s（在%s中）与维度%s（在%s中）不同。"));
public constant ErrorTypes.Message INITIAL_WHEN = ErrorTypes.MESSAGE(139, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("initial部分中不允许when子句。"));
public constant ErrorTypes.Message MODIFICATION_INDEX_NOT_FOUND = ErrorTypes.MESSAGE(140, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("数组组件%s实例化失败，因为索引修改%s无效。\n\t数组组件%s的维度数量多于绑定项%s的维度数量。"));
public constant ErrorTypes.Message DUPLICATE_MODIFICATIONS_WARNING = ErrorTypes.MESSAGE(141, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("对属性%s（在修饰符%s中）存在重复修改。仅保留首个修改项：%s，忽略其余修改项%s。"));
public constant ErrorTypes.Message GENERATECODE_INVARS_HAS_FUNCTION_PTR = ErrorTypes.MESSAGE(142, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("%s包含函数指针类型的输入参数。暂不支持此功能。建议通过另一个无函数指针输入的函数，传入所需参数调用此函数，之后调用此中间函数即可。"));
public constant ErrorTypes.Message LOOKUP_FOUND_WRONG_TYPE = ErrorTypes.MESSAGE(143, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("期望%s是%s类型，但实际找到的是%s类型。"));
public constant ErrorTypes.Message DUPLICATE_ELEMENTS_NOT_SYNTACTICALLY_IDENTICAL = ErrorTypes.MESSAGE(144, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("重复元素因继承元素导致语法不同但语义相同：第一个元素：%s；第二个元素：%s；Modelica规范要求元素必须完全相同。"));
public constant ErrorTypes.Message GENERIC_INST_FUNCTION = ErrorTypes.MESSAGE(145, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("实例化函数%s失败，在作用域%s中。"));
public constant ErrorTypes.Message WRONG_NO_OF_ARGS = ErrorTypes.MESSAGE(146, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s的参数数量错误。"));
public constant ErrorTypes.Message TUPLE_ASSIGN_CREFS_ONLY = ErrorTypes.MESSAGE(147, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("在%s中，仅允许在左侧为组件引用元组时进行元组赋值。"));
public constant ErrorTypes.Message LOOKUP_FUNCTION_GOT_CLASS = ErrorTypes.MESSAGE(148, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("查找函数%s，但找到%s。"));
public constant ErrorTypes.Message NON_STREAM_OPERAND_IN_STREAM_OPERATOR = ErrorTypes.MESSAGE(149, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("操作数'%s'（在运算符'%s'中）不是流变量。"));
public constant ErrorTypes.Message UNBALANCED_CONNECTOR = ErrorTypes.MESSAGE(150, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("连接器%s不平衡：势变量数量（%s）不等于流变量数量（%s）。"));
public constant ErrorTypes.Message RESTRICTION_VIOLATION = ErrorTypes.MESSAGE(151, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类特化违规：%s是%s类型，不是%s类型。"));
public constant ErrorTypes.Message ZERO_STEP_IN_ARRAY_CONSTRUCTOR = ErrorTypes.MESSAGE(152, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("数组构造函数%s中的步长等于0。"));
public constant ErrorTypes.Message RECURSIVE_SHORT_CLASS_DEFINITION = ErrorTypes.MESSAGE(153, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s的短类定义存在递归依赖，其定义依赖于%s。"));
public constant ErrorTypes.Message WRONG_NUMBER_OF_SUBSCRIPTS = ErrorTypes.MESSAGE(154, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s中的下标数量错误，使用了%s个下标（在%s维度数组中）。"));
public constant ErrorTypes.Message FUNCTION_ELEMENT_WRONG_KIND = ErrorTypes.MESSAGE(155, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("函数上下文中不允许存在元素%s"));
public constant ErrorTypes.Message MISSING_BINDING_PROTECTED_RECORD_VAR = ErrorTypes.MESSAGE(156, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("受保护的记录成员%s未绑定值，且无法通过记录构造函数修改。"));
public constant ErrorTypes.Message DUPLICATE_CLASSES_TOP_LEVEL = ErrorTypes.MESSAGE(157, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("不允许顶级存在重复类（得到%s）。"));
public constant ErrorTypes.Message WHEN_EQ_LHS = ErrorTypes.MESSAGE(158, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("when方程的左侧无效：%s。"));
public constant ErrorTypes.Message GENERIC_ELAB_EXPRESSION = ErrorTypes.MESSAGE(159, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("展开表达式%s失败。"));
public constant ErrorTypes.Message EXTENDS_EXTERNAL = ErrorTypes.MESSAGE(160, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("忽略扩展类%s的外部声明。"));
public constant ErrorTypes.Message DOUBLE_DECLARATION_OF_ELEMENTS = ErrorTypes.MESSAGE(161, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("此作用域中已声明名为%s的元素。"));
public constant ErrorTypes.Message INVALID_REDECLARATION_OF_CLASS = ErrorTypes.MESSAGE(162, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类%s的重新声明无效，类扩展仅允许用于继承的类。"));
public constant ErrorTypes.Message MULTIPLE_QUALIFIED_IMPORTS_WITH_SAME_NAME = ErrorTypes.MESSAGE(163, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("此作用域中已存在限定导入名%s。"));
public constant ErrorTypes.Message EXTENDS_INHERITED_FROM_LOCAL_EXTENDS = ErrorTypes.MESSAGE(164, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s在基类%s中被找到。"));
public constant ErrorTypes.Message LOOKUP_FUNCTION_ERROR = ErrorTypes.MESSAGE(165, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("未找到函数%s，在作用域%s中。"));
public constant ErrorTypes.Message ELAB_CODE_EXP_FAILED = ErrorTypes.MESSAGE(166, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("未能将%s解析为%s类型的代码表达式。"));
public constant ErrorTypes.Message EQUATION_TRANSITION_FAILURE = ErrorTypes.MESSAGE(167, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s中不允许存在方程。"));
public constant ErrorTypes.Message METARECORD_CONTAINS_METARECORD_MEMBER = ErrorTypes.MESSAGE(168, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("被调用的联合类型记录（%s）包含一个成员（%s），其类型为联合类型记录，而非联合类型。"));
public constant ErrorTypes.Message INVALID_EXTERNAL_OBJECT = ErrorTypes.MESSAGE(169, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无效的外部对象%s，%s。"));
public constant ErrorTypes.Message CIRCULAR_COMPONENTS = ErrorTypes.MESSAGE(170, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("在作用域%s中发现循环依赖的常量或参数：%s。"));
public constant ErrorTypes.Message FAILURE_TO_DEDUCE_DIMS_FROM_MOD = ErrorTypes.MESSAGE(171, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("无法推导%s的维度，修饰符%s的维度未知。"));
public constant ErrorTypes.Message REPLACEABLE_BASE_CLASS = ErrorTypes.MESSAGE(172, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类'%s'（在'extends %s'中）是可替换类，而基类名称必须具有传递性不可替换属性。"));
public constant ErrorTypes.Message NON_REPLACEABLE_CLASS_EXTENDS = ErrorTypes.MESSAGE(173, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类继承语句中存在不可替换的基类%s。"));
public constant ErrorTypes.Message ERROR_FROM_HERE = ErrorTypes.MESSAGE(174, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("从此处："));
public constant ErrorTypes.Message EXTERNAL_FUNCTION_RESULT_NOT_CREF = ErrorTypes.MESSAGE(175, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("外部函数声明的左侧（结果）不是组件引用：%s。"));
public constant ErrorTypes.Message EXTERNAL_FUNCTION_RESULT_NOT_VAR = ErrorTypes.MESSAGE(176, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("外部函数声明的左侧不是变量。"));
public constant ErrorTypes.Message EXTERNAL_FUNCTION_RESULT_ARRAY_TYPE = ErrorTypes.MESSAGE(177, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("外部函数声明的左侧具有数组类型（%s），但这在规范中是不允许的。您需要将其作为输入传递给函数（最好还带有size()表达式，以避免外部调用中的越界错误）。"));
public constant ErrorTypes.Message INVALID_REDECLARE = ErrorTypes.MESSAGE(178, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("不允许重新声明%s%s%s。"));
public constant ErrorTypes.Message INVALID_TYPE_PREFIX = ErrorTypes.MESSAGE(179, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类型前缀'%s'（在%s%s上）无效，由于已存在类型前缀'%s'。"));
public constant ErrorTypes.Message LINEAR_SYSTEM_INVALID = ErrorTypes.MESSAGE(180, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("线性求解器（%s）争对线性方程组%s返回了无效输入。"));
public constant ErrorTypes.Message LINEAR_SYSTEM_SINGULAR = ErrorTypes.MESSAGE(181, ErrorTypes.SYMBOLIC(), ErrorTypes.WARNING(),
  Gettext.gettext("针对变量%s可能存在结构奇异或数值奇异问题，可能难以求解，因%s，。编译仍将继续。"));
public constant ErrorTypes.Message EMPTY_ARRAY = ErrorTypes.MESSAGE(182, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("数组构造函数不能为空。"));
public constant ErrorTypes.Message LOAD_MODEL_DIFFERENT_VERSIONS = ErrorTypes.MESSAGE(183, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("请求加载包%s（版本为%s），但该包已以版本%s加载。由于它们不是语义化版本，无法判断二者的兼容性。"));
public constant ErrorTypes.Message LOAD_MODEL_FAILED = ErrorTypes.MESSAGE(184, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("加载包%s %s失败。"));
public constant ErrorTypes.Message REPLACEABLE_BASE_CLASS_SIMPLE = ErrorTypes.MESSAGE(185, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("Base class %s is replaceable."));
public constant ErrorTypes.Message INVALID_SIZE_INDEX = ErrorTypes.MESSAGE(186, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("调用索引%s无效（在size(%s)时），有效索引范围为[1,%s]。"));
public constant ErrorTypes.Message ALGORITHM_TRANSITION_FAILURE = ErrorTypes.MESSAGE(187, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s中不允许算法部分。"));
public constant ErrorTypes.Message FAILURE_TO_DEDUCE_DIMS_NO_MOD = ErrorTypes.MESSAGE(188, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("由于缺少绑定方程，无法推导维度%s（在%s中）。"));
public constant ErrorTypes.Message FUNCTION_MULTIPLE_ALGORITHM = ErrorTypes.MESSAGE(189, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("函数%s中多个算法部分的行为不是标准Modelica。将按声明或继承的顺序执行这些部分（与继承的输入/输出参数顺序相同，这也未标准化）。"));
public constant ErrorTypes.Message STATEMENT_GENERIC_FAILURE = ErrorTypes.MESSAGE(190, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("实例化语句失败：\n%s"));
public constant ErrorTypes.Message EXTERNAL_NOT_SINGLE_RESULT = ErrorTypes.MESSAGE(191, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s是外部函数%s中的未绑定输出。请将其添加到外部声明或添加默认绑定。"));
public constant ErrorTypes.Message FUNCTION_UNUSED_INPUT = ErrorTypes.MESSAGE(192, ErrorTypes.SYMBOLIC(), ErrorTypes.WARNING(),
  Gettext.gettext("未使用输入变量%s，在函数%s中。"));
public constant ErrorTypes.Message ARRAY_TYPE_MISMATCH = ErrorTypes.MESSAGE(193, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("数组类型不匹配：%s和%s。"));
public constant ErrorTypes.Message VECTORIZE_TWO_UNKNOWN = ErrorTypes.MESSAGE(194, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("由于找到两个for迭代器%s和%s，无法向量化具有未知维度的调用。"));
public constant ErrorTypes.Message FUNCTION_SLOT_VARIABILITY = ErrorTypes.MESSAGE(195, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("实参%s=%s的可变性（调用函数%s时）为%s，其并非%s类型的表达式。"));
public constant ErrorTypes.Message INVALID_ARRAY_DIM_IN_CONVERSION_OP = ErrorTypes.MESSAGE(196, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("参数维度%s无效（在函数%s中），期望维度大小为%s，但实际得到%s。"));
public constant ErrorTypes.Message DUPLICATE_REDECLARATION = ErrorTypes.MESSAGE(197, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s在此作用域中已被重新声明。"));
public constant ErrorTypes.Message INVALID_FUNCTION_VAR_TYPE = ErrorTypes.MESSAGE(198, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类型%s无效，函数组件%s中。"));
public constant ErrorTypes.Message IMBALANCED_EQUATIONS = ErrorTypes.MESSAGE(199, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("模型的独立子集具有不平衡的方程数量（%s）和变量数量（%s）。\n变量：\n%s\n方程：\n%s"));
public constant ErrorTypes.Message EQUATIONS_VAR_NOT_DEFINED = ErrorTypes.MESSAGE(200, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("变量%s未在任何方程中被引用，可能是进过符号运算后。"));
public constant ErrorTypes.Message NON_FORMAL_PUBLIC_FUNCTION_VAR = ErrorTypes.MESSAGE(201, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("无效的公共变量%s，非输入/输出的函数变量必须是受保护的。"));
public constant ErrorTypes.Message PROTECTED_FORMAL_FUNCTION_VAR = ErrorTypes.MESSAGE(202, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无效的受保护变量%s，输入/输出的函数变量必须是公共的。"));
public constant ErrorTypes.Message UNFILLED_SLOT = ErrorTypes.MESSAGE(203, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("函数调用未提供函数参数%s，且该参数没有默认值。"));
public constant ErrorTypes.Message SAME_CONNECT_INSTANCE = ErrorTypes.MESSAGE(204, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("connect(%s, %s)连接相同的连接器实例！该connect方程将被忽略。"));
public constant ErrorTypes.Message STACK_OVERFLOW = ErrorTypes.MESSAGE(205, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("计算%s时发生栈溢出。"));
public constant ErrorTypes.Message UNKNOWN_DEBUG_FLAG = ErrorTypes.MESSAGE(206, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("未知的调试标志%s。"));
public constant ErrorTypes.Message INVALID_FLAG_TYPE = ErrorTypes.MESSAGE(207, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("标志%s的类型无效，期望%s，但实际得到%s。"));
public constant ErrorTypes.Message CHANGED_STD_VERSION = ErrorTypes.MESSAGE(208, ErrorTypes.SCRIPTING(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("Modelica语言版本设置为%s，由于加载MSL %s。"));
public constant ErrorTypes.Message SIMPLIFY_FIXPOINT_MAXIMUM = ErrorTypes.MESSAGE(209, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("表达式简化迭代达到固定点最大值，这可能是性能瓶颈。最后两次迭代为：%s和%s。"));
public constant ErrorTypes.Message UNKNOWN_OPTION = ErrorTypes.MESSAGE(210, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("未知选项%s。"));
public constant ErrorTypes.Message SUBSCRIPTED_MODIFIER = ErrorTypes.MESSAGE(211, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("带下标的修饰符是非法的。"));
public constant ErrorTypes.Message TRANS_VIOLATION = ErrorTypes.MESSAGE(212, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类特化违规：%s是%s，不能包含%s。"));
public constant ErrorTypes.Message INSERT_CLASS = ErrorTypes.MESSAGE(213, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("插入类%s%s失败，可用类为：%s"));
public constant ErrorTypes.Message MISSING_MODIFIED_ELEMENT = ErrorTypes.MESSAGE(214, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("未找到被修改的元素%s，在类%s中。"));
public constant ErrorTypes.Message INVALID_REDECLARE_IN_BASIC_TYPE = ErrorTypes.MESSAGE(215, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s的重新声明无效，基本类型的属性不能重新声明。"));
public constant ErrorTypes.Message MISMATCHED_FLOW_IN_STREAM_CONNECTOR = ErrorTypes.MESSAGE(216, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无效的流连接器%s：流连接器必须仅有一个流变量，此连接器有%s个流变量。"));
public constant ErrorTypes.Message CONDITION_TYPE_ERROR = ErrorTypes.MESSAGE(217, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("条件'%s'（在组件%s中）类型不匹配。期望布尔表达式，但得到类型为%s的表达式。"));
public constant ErrorTypes.Message SIMPLIFY_CONSTANT_ERROR = ErrorTypes.MESSAGE(218, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("编译器无法对表达式%s执行常量折叠。"));
public constant ErrorTypes.Message SUM_EXPECTED_ARRAY = ErrorTypes.MESSAGE(219, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("在sum(%s)中，表达式的类型为%s，但要求是内置数组类型（任意维度）。"));
public constant ErrorTypes.Message INVALID_CLASS_RESTRICTION = ErrorTypes.MESSAGE(220, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("特化类类型'%s'（在组件%s中）无效。"));
public constant ErrorTypes.Message CONNECT_IN_INITIAL_EQUATION = ErrorTypes.MESSAGE(221, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("初始方程段中不允许存在connect方程。"));
public constant ErrorTypes.Message FINAL_COMPONENT_OVERRIDE = ErrorTypes.MESSAGE(222, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("尝试覆盖最终(final)元素%s，用修饰符'%s'。"));
public constant ErrorTypes.Message NOTIFY_LOAD_MODEL_DUE_TO_USES = ErrorTypes.MESSAGE(223, ErrorTypes.SCRIPTING(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("已自动加载包%s %s，由于%s中的uses注释。"));
public constant ErrorTypes.Message REINIT_MUST_BE_REAL = ErrorTypes.MESSAGE(224, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("reinit的第一个参数必须是Real的子类型，但%s的类型为%s。"));
public constant ErrorTypes.Message REINIT_MUST_BE_VAR = ErrorTypes.MESSAGE(225, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("reinit的第一个参数必须是连续时间变量，但%s是%s。"));
public constant ErrorTypes.Message CONNECT_TWO_SOURCES = ErrorTypes.MESSAGE(226, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("连接%s到%s时连接了两个信号源。"));
public constant ErrorTypes.Message INNER_OUTER_FORMAL_PARAMETER = ErrorTypes.MESSAGE(227, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("的前缀%s无效，在形参%s上。"));
public constant ErrorTypes.Message REDECLARE_NONEXISTING_ELEMENT = ErrorTypes.MESSAGE(228, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("元素%s的重新声明非法，不存在具有该名称的继承元素。"));
public constant ErrorTypes.Message INVALID_ARGUMENT_TYPE_FIRST_ARRAY = ErrorTypes.MESSAGE(229, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s的第一个参数必须是数组表达式。"));
public constant ErrorTypes.Message INVALID_ARGUMENT_TYPE_BRANCH_FIRST = ErrorTypes.MESSAGE(230, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("第一个参数'%s'（在%s中）必须为A.R格式，其中A是连接器(connector)，R是过定类型/记录(over-determined type/record)。"));
public constant ErrorTypes.Message INVALID_ARGUMENT_TYPE_BRANCH_SECOND = ErrorTypes.MESSAGE(231, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("第二个参数'%s'（在%s中）必须为A.R格式，其中A是连接器(connector)，R是过定类型/记录(over-determined type/record)。"));
public constant ErrorTypes.Message INVALID_ARGUMENT_TYPE_OVERDET_FIRST = ErrorTypes.MESSAGE(232, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s的第一个参数必须是过定类型或记录(over-determined type/record)。"));
public constant ErrorTypes.Message INVALID_ARGUMENT_TYPE_OVERDET_SECOND = ErrorTypes.MESSAGE(233, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s的第二个参数必须是过定类型或记录(over-determined type/record)。"));
public constant ErrorTypes.Message LIBRARY_ONE_PACKAGE_PER_FILE = ErrorTypes.MESSAGE(234, ErrorTypes.GRAMMAR(), ErrorTypes.ERROR(),
  Gettext.gettext("Modelica库文件应仅包含一个包，但检测到以下类：%s。"));
public constant ErrorTypes.Message LIBRARY_UNEXPECTED_WITHIN = ErrorTypes.MESSAGE(235, ErrorTypes.GRAMMAR(), ErrorTypes.ERROR(),
  Gettext.gettext("预期该包包含语句%s，但实际得到的是%s。"));
public constant ErrorTypes.Message LIBRARY_UNEXPECTED_NAME = ErrorTypes.MESSAGE(236, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("预期该包包含语句%s，但实际得到的是%s。"));
public constant ErrorTypes.Message PACKAGE_MO_NOT_IN_ORDER = ErrorTypes.MESSAGE(237, ErrorTypes.GRAMMAR(), ErrorTypes.WARNING(),
  Gettext.gettext("package.mo文件中的元素需要与package.order文件中的相对顺序相同。检测到名为%s的元素，此前它并不是列表中的下一个待添加元素，但此元素已被添加。"));
public constant ErrorTypes.Message LIBRARY_EXPECTED_PARTS = ErrorTypes.MESSAGE(238, ErrorTypes.GRAMMAR(), ErrorTypes.ERROR(),
  Gettext.gettext("%s是一个package.mo文件，其必须基于类的基础部分，即不能是类继承语句、派生类或枚举类型。"));
public constant ErrorTypes.Message PACKAGE_ORDER_FILE_NOT_FOUND = ErrorTypes.MESSAGE(239, ErrorTypes.GRAMMAR(), ErrorTypes.WARNING(),
  Gettext.gettext("%s已在package.order文件中被引用，但在package.mo、%s/package.mo或%s.mo中未找到该元素。"));
public constant ErrorTypes.Message FOUND_ELEMENT_NOT_IN_ORDER_FILE = ErrorTypes.MESSAGE(240, ErrorTypes.GRAMMAR(), ErrorTypes.WARNING(),
  Gettext.gettext("检测到元素%s，其未在package.order文件中被引用。"));
public constant ErrorTypes.Message ORDER_FILE_COMPONENTS = ErrorTypes.MESSAGE(241, ErrorTypes.GRAMMAR(), ErrorTypes.WARNING(),
  Gettext.gettext("package.order文件中引用的组件必须整块移动。要么将常量拆分到不同行，要么在package.order文件中使它们连续排列。"));
public constant ErrorTypes.Message GUARD_EXPRESSION_TYPE_MISMATCH = ErrorTypes.MESSAGE(242, ErrorTypes.GRAMMAR(), ErrorTypes.ERROR(),
  Gettext.gettext("保护表达式必须是布尔类型，但得到的表达式类型为%s。"));
public constant ErrorTypes.Message FUNCTION_RETURNS_META_ARRAY = ErrorTypes.MESSAGE(243, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("不支持返回Array<...>类型的用户自定义函数调用：%s。"));
public constant ErrorTypes.Message ASSIGN_UNKNOWN_ERROR = ErrorTypes.MESSAGE(244, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("因未知原因无法展开赋值：%s := %s。"));
public constant ErrorTypes.Message WARNING_DEF_USE = ErrorTypes.MESSAGE(245, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("变量%s未定义（未赋值）即被使用。该变量可能存在其他类似使用场景。"));
public constant ErrorTypes.Message EXP_TYPE_MISMATCH = ErrorTypes.MESSAGE(246, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("表达式'%s'的类型为%s，期望类型为%s。"));
public constant ErrorTypes.Message PACKAGE_ORDER_DUPLICATES = ErrorTypes.MESSAGE(247, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("在package.order文件中发现重复名称：%s。"));
public constant ErrorTypes.Message ERRONEOUS_TYPE_ERROR = ErrorTypes.MESSAGE(248, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("检测到类型不匹配错误，但类型%s本应匹配。\n这是错误可能是由编译器错误引起。"));
public constant ErrorTypes.Message REINIT_MUST_BE_VAR_OR_ARRAY = ErrorTypes.MESSAGE(249, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("reinit的第一个参数必须是Real类型的变量或此类变量的数组。"));
public constant ErrorTypes.Message SLICE_ASSIGN_NON_ARRAY = ErrorTypes.MESSAGE(250, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("不能将切片赋值给未初始化的数组%s。"));
public constant ErrorTypes.Message EXTERNAL_ARG_WRONG_EXP = ErrorTypes.MESSAGE(251, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("表达式%s不能作为外部参数。仅允许标识符、标量常量和size表达式。"));
public constant ErrorTypes.Message OPERATOR_FUNCTION_NOT_EXPECTED = ErrorTypes.MESSAGE(252, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("仅'type operator record'类型的类可包含'type operator function'类型元素；检测到元素%s，在限制条件为'%s'的类中。"));
public constant ErrorTypes.Message OPERATOR_FUNCTION_EXPECTED = ErrorTypes.MESSAGE(253, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("'operator record'类型的类仅可包含'type operator function'类型元素；元素%s的约束类型为'%s'。"));
public constant ErrorTypes.Message STRUCTURAL_SINGULAR_INITIAL_SYSTEM = ErrorTypes.MESSAGE(254, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("初始化问题结构奇异，排序方程时发现错误 \n %s 变量为 \n %s"));
public constant ErrorTypes.Message UNFIXED_PARAMETER_WITH_BINDING = ErrorTypes.MESSAGE(255, ErrorTypes.SYMBOLIC(), ErrorTypes.WARNING(),
  Gettext.gettext("参数%s的fixed属性设为false,且存在绑定方程%s = %s，该绑定方程可能存在冗余。\n将fixed设置为false通常意味着需要通过额外的初始方程来确定该参数值。旧的Modelica工具会忽略此绑定方程，但这不符合Modelica规范要求。请移除该参数的绑定方程，或将参数绑定到另一个fixed = false且无绑定方程的参数上。"));
public constant ErrorTypes.Message UNFIXED_PARAMETER_WITH_BINDING_31 = ErrorTypes.MESSAGE(256, ErrorTypes.SYMBOLIC(), ErrorTypes.WARNING(),
  Gettext.gettext("参数%s的fixed属性设为false,且存在绑定方程%s = %s，该绑定方程可能存在冗余，因此绑定方程将被忽略。"));
public constant ErrorTypes.Message UNFIXED_PARAMETER_WITH_BINDING_AND_START_VALUE_31 = ErrorTypes.MESSAGE(257, ErrorTypes.SYMBOLIC(), ErrorTypes.WARNING(),
  Gettext.gettext("参数%s的fixed属性设为false，包含初始值start = %s，且具有绑定方程%s = %s，该绑定方程可能存在冗余，因此绑定方程将被忽略。"));
public constant ErrorTypes.Message BACKENDDAEINFO_LOWER = ErrorTypes.MESSAGE(258, ErrorTypes.SYMBOLIC(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("经过前端处理并创建后端所用数据结构后的模型统计信息：\n * 方程数量：%s\n * 变量数量：%s"));
public constant ErrorTypes.Message BACKENDDAEINFO_STATISTICS = ErrorTypes.MESSAGE(259, ErrorTypes.SYMBOLIC(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("%s阶段后端处理完成后的模型统计信息：\n * 独立子系统数量：%s\n * 状态数量：%s\n * 离散变量数量：%s\n * 离散状态数量：%s\n * 时钟状态数量：%s\n * 顶层输入数量：%s"));
public constant ErrorTypes.Message BACKENDDAEINFO_MIXED = ErrorTypes.MESSAGE(260, ErrorTypes.SYMBOLIC(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("混合方程统计：\n * 含单个方程的混合系统：%s\n * 含数组方程的混合系统：%s\n * 含算法的混合系统：%s\n * 含复杂方程的混合系统：%s\n * 具有常数雅可比矩阵的混合系统：%s\n * 具有线性雅可比矩阵的混合系统：%s\n * 具有非线性雅可比矩阵的混合系统：%s\n * 具有解析雅可比矩阵的混合系统：%s\n * 具有线性撕裂系统的混合系统：%s\n * 具有非线性撕裂系统的混合系统：%s"));
public constant ErrorTypes.Message BACKENDDAEINFO_STRONGCOMPONENT_STATISTICS = ErrorTypes.MESSAGE(261, ErrorTypes.SYMBOLIC(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("%s的强组件统计（%s）：\n * 单个方程（赋值）：%s\n * 数组方程：%s\n * 算法块：%s\n * 记录方程：%s\n * When方程：%s\n * If方程：%s\n * 方程系统（未撕裂）：%s\n * 撕裂方程系统：%s\n * 混合（连续/离散）方程系统：%s"));
public constant ErrorTypes.Message BACKENDDAEINFO_SYSTEMS = ErrorTypes.MESSAGE(262, ErrorTypes.SYMBOLIC(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("方程系统详情（未撕裂）：\n * 常数雅可比矩阵（大小）：%s\n * 线性雅可比矩阵（大小，密度）：%s\n * 非线性雅可比矩阵（大小）：%s\n * 无解析雅可比矩阵（大小）：%s"));
public constant ErrorTypes.Message BACKENDDAEINFO_TORN = ErrorTypes.MESSAGE(263, ErrorTypes.SYMBOLIC(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("%s撕裂集的撕裂系统详情：\n * 线性撕裂系统（迭代变量数，内部变量数，密度）：%s\n * 非线性撕裂系统（迭代变量数，内部变量数）：%s"));
public constant ErrorTypes.Message BACKEND_DAE_TO_MODELICA = ErrorTypes.MESSAGE(264, ErrorTypes.SYMBOLIC(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("以下类Modelica模型表示'%s'阶段的后端微分代数方程(DAE)：\n%s"));
public constant ErrorTypes.Message NEGATIVE_DIMENSION_INDEX = ErrorTypes.MESSAGE(265, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("组件%s的维度索引为负值（%s）。"));
public constant ErrorTypes.Message GENERATE_SEPARATE_CODE_DEPENDENCIES_FAILED = ErrorTypes.MESSAGE(266, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("获取包%s的依赖失败。可能存在对不存在包的导入。"));
public constant ErrorTypes.Message CYCLIC_DEFAULT_VALUE = ErrorTypes.MESSAGE(267, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("%s的默认值导致循环依赖。"));
public constant ErrorTypes.Message NAMED_ARG_TYPE_MISMATCH = ErrorTypes.MESSAGE(268, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("函数调用{0}({1}:{2})中命名参数存在类型不匹配问题。该参数的实际类型为：\n  {3}\n预期类型为：\n  {4}"));
public constant ErrorTypes.Message ARG_TYPE_MISMATCH = ErrorTypes.MESSAGE(269, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("位置参数{0}存在类型不匹配问题，函数调用{1}({2}:{3})中。该参数的实际类型为：\n  {4}\n预期类型为：\n  {5}"));
public constant ErrorTypes.Message OP_OVERLOAD_MULTIPLE_VALID = ErrorTypes.MESSAGE(270, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("运算符重载要求存在且仅存在一个匹配的表达式，但检测到%s个表达式：%s"));
public constant ErrorTypes.Message OP_OVERLOAD_OPERATOR_NOT_INPUT = ErrorTypes.MESSAGE(271, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("运算符%s不是重载函数%s的输入。"));
public constant ErrorTypes.Message NOTIFY_FRONTEND_STRUCTURAL_PARAMETERS = ErrorTypes.MESSAGE(272, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("前端已求解以下结构参数：%s\n结构参数是指用于计算数组维度或特定条件方程（if-equations）或条件表达式(if-expressions)等场景中进行分支选择的参数。"));
public constant ErrorTypes.Message SIMPLIFICATION_TYPE = ErrorTypes.MESSAGE(273, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("表达式简化'%s'→'%s'将类型从%s更改为%s。"));
public constant ErrorTypes.Message VECTORIZE_CALL_DIM_MISMATCH = ErrorTypes.MESSAGE(274, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无法向量化函数调用，因为参数%s=%s和%s=%s的维度不匹配（%s和%s）。"));
public constant ErrorTypes.Message TCOMPLEX_MULTIPLE_NAMES = ErrorTypes.MESSAGE(275, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("非元组复杂类型说明符必须仅包含一个类型名：%s。"));
public constant ErrorTypes.Message TCOMPLEX_TUPLE_ONE_NAME = ErrorTypes.MESSAGE(276, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("元组复杂类型说明符需要有多个类型名：%s。"));
public constant ErrorTypes.Message ENUM_DUPLICATES = ErrorTypes.MESSAGE(277, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("枚举存在重复名称：%s（在列表%s中）。"));
public constant ErrorTypes.Message RESERVED_IDENTIFIER = ErrorTypes.MESSAGE(278, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("标识符%s是为同名内置元素保留的。"));
public constant ErrorTypes.Message NOTIFY_PKG_FOUND = ErrorTypes.MESSAGE(279, ErrorTypes.SCRIPTING(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("您可以使用以下命令之一安装请求的包：\n%s。"));
public constant ErrorTypes.Message DERIVATIVE_FUNCTION_CONTEXT = ErrorTypes.MESSAGE(280, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("函数上下文中不允许使用der()运算符（可能的解决方案：将导数作为显式输入传入；使用块(block)而非函数(function)）。"));
public constant ErrorTypes.Message RETURN_OUTSIDE_FUNCTION = ErrorTypes.MESSAGE(281, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("‘return’不能在函数外部使用。"));
public constant ErrorTypes.Message EXT_LIBRARY_NOT_FOUND = ErrorTypes.MESSAGE(282, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("在以下位置均未找到库%s：%s"));
public constant ErrorTypes.Message EXT_LIBRARY_NOT_FOUND_DESPITE_COMPILATION_SUCCESS = ErrorTypes.MESSAGE(283, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("未找到库%s，的编译命令%s（目录%s中）执行成功。"));
public constant ErrorTypes.Message GENERATE_SEPARATE_CODE_DEPENDENCIES_FAILED_UNKNOWN_PACKAGE = ErrorTypes.MESSAGE(284, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("获取包%s的依赖失败。包%s中包含对不存在的包%s的导入语句。"));
public constant ErrorTypes.Message USE_OF_PARTIAL_CLASS = ErrorTypes.MESSAGE(285, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("组件%s包含部分类%s的定义，请将其重新声明为任何与%s兼容的包。"));
public constant ErrorTypes.Message SCANNER_ERROR = ErrorTypes.MESSAGE(286, ErrorTypes.SYNTAX(), ErrorTypes.ERROR(),
  Gettext.gettext("语法错误，无法识别的输入：%s。"));
public constant ErrorTypes.Message SCANNER_ERROR_LIMIT = ErrorTypes.MESSAGE(287, ErrorTypes.SYNTAX(), ErrorTypes.ERROR(),
  Gettext.gettext("其他语法错误已被忽略。"));
public constant ErrorTypes.Message INVALID_TIME_SCOPE = ErrorTypes.MESSAGE(288, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("内置变量‘time’仅可在模型(model)或块(block)中使用。"));
public constant ErrorTypes.Message NO_JACONIAN_TORNLINEAR_SYSTEM = ErrorTypes.MESSAGE(289, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("撕裂线性系统无符号雅可比矩阵，且目前暂无数值求解方法。请使用模块\"calculateStrongComponentJacobians\"编译，为撕裂线性系统提供符号雅可比矩阵。"));
public constant ErrorTypes.Message EXT_FN_SINGLE_RETURN_ARRAY = ErrorTypes.MESSAGE(290, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("对于仅含单个输出且无显示映射的外部声明，其输出默认被定义为等号左侧变量lhs，但语言%s不支持数组变量采用此方式。将把输出作为输入处理，建议使用显式映射而非隐式映射以抑制此警告。"));
public constant ErrorTypes.Message RHS_TUPLE_EXPRESSION = ErrorTypes.MESSAGE(291, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("元组表达式仅允许出现在赋值语句或方程的左侧，且右侧需为单个函数调用。当前得到的表达式为：%s。"));
public constant ErrorTypes.Message EACH_ON_NON_ARRAY = ErrorTypes.MESSAGE(292, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("修改非数组元素%s时使用了‘each’。"));
public constant ErrorTypes.Message BUILTIN_EXTENDS_INVALID_ELEMENTS = ErrorTypes.MESSAGE(293, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("继承自内置类型%s的类不能包含其他元素。"));
public constant ErrorTypes.Message INITIAL_CALL_WARNING = ErrorTypes.MESSAGE(294, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("initial()仅可用作when条件（格式为when initial()或when {..., initial(), ...}），但当前得到条件为‘%s’。"));
public constant ErrorTypes.Message RANGE_TYPE_MISMATCH = ErrorTypes.MESSAGE(295, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("范围中存在类型不匹配：‘%s’的类型\n  %s\n与‘%s’的类型\n  %s不兼容。"));
public constant ErrorTypes.Message RANGE_TOO_SMALL_STEP = ErrorTypes.MESSAGE(296, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("范围中的步长%s过小。"));
public constant ErrorTypes.Message RANGE_INVALID_STEP = ErrorTypes.MESSAGE(297, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s类型的范围不能指定步长。"));
public constant ErrorTypes.Message RANGE_INVALID_TYPE = ErrorTypes.MESSAGE(298, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("范围中存在无效的类型%s。"));
public constant ErrorTypes.Message CLASS_EXTENDS_MISSING_REDECLARE = ErrorTypes.MESSAGE(299, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("类继承语句%s缺少redeclare前缀，但仍按重新声明(redeclare)处理。"));
public constant ErrorTypes.Message CYCLIC_DIMENSIONS = ErrorTypes.MESSAGE(300, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("维度%s（在模型%s中，对应参数/变量 '%s'）因存在循环依赖无法求值。"));
public constant ErrorTypes.Message INVALID_DIMENSION_TYPE = ErrorTypes.MESSAGE(301, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("维度‘%s’（在类型%s中）并非整数表达式、枚举或布尔类型名。"));
public constant ErrorTypes.Message NON_PARAMETER_EXPRESSION_DIMENSION = ErrorTypes.MESSAGE(302, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("表达式“%s”用于确定维度“%s”的大小，该维度属于“%s”，但该表达式不是可求值的参数表达式。"));
public constant ErrorTypes.Message INVALID_TYPENAME_USE = ErrorTypes.MESSAGE(303, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("此上下文中不允许类型名称‘%s’。"));
public constant ErrorTypes.Message FOUND_WRONG_INNER_ELEMENT = ErrorTypes.MESSAGE(305, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("检测到inner%s%s，而非预期的%s。"));
public constant ErrorTypes.Message FOUND_OTHER_BASECLASS = ErrorTypes.MESSAGE(306, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("实例化继承类后，为继承类%s发现了其他基类。"));
public constant ErrorTypes.Message OUTER_ELEMENT_MOD = ErrorTypes.MESSAGE(307, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("发现修饰符‘%s’,在outer元素%s上。"));
public constant ErrorTypes.Message OUTER_LONG_CLASS = ErrorTypes.MESSAGE(308, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("非法的outer类%s，outer类仅可使用短类定义声明。"));
public constant ErrorTypes.Message MISSING_INNER_ADDED = ErrorTypes.MESSAGE(309, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("未找到outer%s%s对应的inner声明，已自动生成。"));
public constant ErrorTypes.Message MISSING_INNER_MESSAGE = ErrorTypes.MESSAGE(310, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("缺少inner的诊断消息： %s"));
public constant ErrorTypes.Message INVALID_CONNECTOR_FORM = ErrorTypes.MESSAGE(311, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s不是有效的连接器形式，连接器必须为c1.c2...cn或m.c（其中c是连接器，m是非连接器）。"));
public constant ErrorTypes.Message CONNECTOR_PREFIX_OUTSIDE_CONNECTOR = ErrorTypes.MESSAGE(312, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("在连接器声明外部使用前缀‘%s’。"));
public constant ErrorTypes.Message EXTERNAL_OBJECT_INVALID_ELEMENT = ErrorTypes.MESSAGE(313, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("外部对象%s包含无效元素‘%s’。"));
public constant ErrorTypes.Message EXTERNAL_OBJECT_MISSING_STRUCTOR = ErrorTypes.MESSAGE(314, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("外部对象%s缺少%s。"));
public constant ErrorTypes.Message MULTIPLE_SECTIONS_IN_FUNCTION = ErrorTypes.MESSAGE(315, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("函数%s有多个算法部分或外部声明。"));
public constant ErrorTypes.Message INVALID_EXTERNAL_LANGUAGE = ErrorTypes.MESSAGE(316, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("‘%s’不是外部函数的有效语言。"));
public constant ErrorTypes.Message SUBSCRIPT_TYPE_MISMATCH = ErrorTypes.MESSAGE(317, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("下标‘%s’的类型为%s，期望类型为%s。"));
public constant ErrorTypes.Message EXP_INVALID_IN_FUNCTION = ErrorTypes.MESSAGE(318, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("函数中不允许%s。"));
public constant ErrorTypes.Message NO_MATCHING_FUNCTION_FOUND_NFINST = ErrorTypes.MESSAGE(319, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("未找到与%s匹配的函数。\n候选函数为：\n  %s"));
public constant ErrorTypes.Message ARGUMENT_OUT_OF_RANGE = ErrorTypes.MESSAGE(320, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("参数%s（在%s中）超出范围（%s）"));
public constant ErrorTypes.Message UNBOUND_CONSTANT = ErrorTypes.MESSAGE(321, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("常量%s在未赋值的情况下被使用。"));
public constant ErrorTypes.Message INVALID_ARGUMENT_VARIABILITY = ErrorTypes.MESSAGE(322, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("参数%s（在%s中）必须是%s表达式，但%s是%s。"));
public constant ErrorTypes.Message AMBIGUOUS_MATCHING_FUNCTIONS_NFINST = ErrorTypes.MESSAGE(323, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("为%s找到匹配的函数存在歧义；候选函数如下：\n  %s"));
public constant ErrorTypes.Message AMBIGUOUS_MATCHING_OPERATOR_FUNCTIONS_NFINST = ErrorTypes.MESSAGE(324, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("为%s找到匹配的重载运算符函数存在歧义；候选函数如下：\n  %s"));
public constant ErrorTypes.Message REDECLARE_CONDITION = ErrorTypes.MESSAGE(325, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s的重新声明无效，重新声明不能具有条件属性。"));
public constant ErrorTypes.Message REDECLARE_OF_CONSTANT = ErrorTypes.MESSAGE(326, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s是常量，不能重新声明。"));
public constant ErrorTypes.Message REDECLARE_MISMATCHED_PREFIX = ErrorTypes.MESSAGE(327, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("重新声明‘%s%s’无效，原始元素声明为‘%s’。"));
public constant ErrorTypes.Message EXTERNAL_ARG_NONCONSTANT_SIZE_INDEX = ErrorTypes.MESSAGE(328, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("外部参数‘%s’无效，维度索引必须是常量表达式。"));
public constant ErrorTypes.Message FAILURE_TO_DEDUCE_DIMS_EACH = ErrorTypes.MESSAGE(329, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("由于绑定方程上的‘each’前缀，无法推导维度%s（在‘%s’中）。"));
public constant ErrorTypes.Message MISSING_TYPE_BASETYPE = ErrorTypes.MESSAGE(330, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类型‘%s’未继承基本类型。"));
public constant ErrorTypes.Message ASSERT_TRIGGERED_WARNING = ErrorTypes.MESSAGE(331, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("触发断言：%s"));
public constant ErrorTypes.Message ASSERT_TRIGGERED_ERROR = ErrorTypes.MESSAGE(332, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("触发断言：%s"));
public constant ErrorTypes.Message TERMINATE_TRIGGERED = ErrorTypes.MESSAGE(333, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("触发终止：%s"));
public constant ErrorTypes.Message EVAL_RECURSION_LIMIT_REACHED = ErrorTypes.MESSAGE(334, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("超出了递归限制（%s），计算%s时。"));
public constant ErrorTypes.Message UNASSIGNED_FUNCTION_OUTPUT = ErrorTypes.MESSAGE(335, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("输出参数%s未被赋值"));
public constant ErrorTypes.Message INVALID_WHEN_STATEMENT_CONTEXT = ErrorTypes.MESSAGE(336, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("when语句不能在函数、while、if或for子句内部使用。"));
public constant ErrorTypes.Message MISSING_FUNCTION_DERIVATIVE_NAME = ErrorTypes.MESSAGE(337, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("函数‘%s’的导数注释未指定导数函数。"));
public constant ErrorTypes.Message INVALID_FUNCTION_ANNOTATION_ATTR = ErrorTypes.MESSAGE(338, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("‘%s’不是有效的函数%s属性。"));
public constant ErrorTypes.Message INVALID_FUNCTION_ANNOTATION_INPUT = ErrorTypes.MESSAGE(339, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("‘%s’不是函数‘%s’的输入。"));
public constant ErrorTypes.Message OPERATOR_OVERLOADING_ONE_OUTPUT_ERROR = ErrorTypes.MESSAGE(340, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("运算符%s必须仅有一个输出。"));
public constant ErrorTypes.Message OPERATOR_OVERLOADING_INVALID_OUTPUT_TYPE = ErrorTypes.MESSAGE(341, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("输出‘%s’（在运算符%s中）必须是类型%s，实际得到类型%s。"));
public constant ErrorTypes.Message OPERATOR_NOT_ENCAPSULATED = ErrorTypes.MESSAGE(342, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("运算符%s未被封装。"));
public constant ErrorTypes.Message NO_SUCH_INPUT_PARAMETER = ErrorTypes.MESSAGE(343, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("函数%s没有名为%s的输入参数。"));
public constant ErrorTypes.Message INVALID_REDUCTION_TYPE = ErrorTypes.MESSAGE(344, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无效的表达式“%s”，其类型为%s，出现在%s归约中，期望类型为%s。"));
public constant ErrorTypes.Message INVALID_COMPONENT_PREFIX = ErrorTypes.MESSAGE(345, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("前缀“%s”用于组件“%s”在类特化“%s”中不被允许。"));
public constant ErrorTypes.Message INVALID_CARDINALITY_CONTEXT = ErrorTypes.MESSAGE(346, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("cardinality（基数函数）仅可用于if语句/方程的条件表达式中或assert（断言函数）中。"));
public constant ErrorTypes.Message VARIABLE_BINDING_DIMS_MISMATCH = ErrorTypes.MESSAGE(347, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("绑定赋值‘%s’存在类型不匹配问题，预期数组维度为%s，实际得到的数组维度为%s。"));
public constant ErrorTypes.Message MODIFIER_NON_ARRAY_TYPE_ERROR = ErrorTypes.MESSAGE(348, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("非数组修改‘%s’（在数组组件‘%s’中），可能是由于缺少‘each’。"));
public constant ErrorTypes.Message INST_RECURSION_LIMIT_REACHED = ErrorTypes.MESSAGE(349, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("实例化‘%s’时达到递归限制。"));
public constant ErrorTypes.Message WHEN_IF_VARIABLE_MISMATCH = ErrorTypes.MESSAGE(350, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("when方程内的条件方程（if-equation），其所有分支左侧的组件引用集合必须保持一致。"));
public constant ErrorTypes.Message DIMENSION_DEDUCTION_FROM_BINDING_FAILURE = ErrorTypes.MESSAGE(351, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("维度%s（在‘%s’中）无法从该组件的绑定方程‘%s’中推导得出。"));
public constant ErrorTypes.Message NON_REAL_FLOW_OR_STREAM = ErrorTypes.MESSAGE(352, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("前缀‘%s’无效，在非Real组件‘%s’上。"));
public constant ErrorTypes.Message LIBRARY_UNEXPECTED_NAME_CASE_SENSITIVE = ErrorTypes.MESSAGE(353, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("预期该包包含语句%s，但实际得到的是%s。"));
public constant ErrorTypes.Message PACKAGE_ORDER_CASE_SENSITIVE = ErrorTypes.MESSAGE(354, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("package.order文件包含类%s，预期存储在文件%s中，但似乎命名为%s。由于仅名称大小写不同，继续处理。"));
public constant ErrorTypes.Message REDECLARE_CLASS_NON_SUBTYPE = ErrorTypes.MESSAGE(355, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("重新声明的%s‘%s’并不是被重新声明元素的子类型。"));
public constant ErrorTypes.Message REDECLARE_ENUM_NON_SUBTYPE = ErrorTypes.MESSAGE(356, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("重新声明的枚举‘%s’不是被重新声明元素的子类型，对通用可替换枚举可使用enumeration(:)。"));
public constant ErrorTypes.Message CONDITIONAL_COMPONENT_INVALID_CONTEXT = ErrorTypes.MESSAGE(357, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("条件组件‘%s’在非connect上下文中使用。"));
public constant ErrorTypes.Message OPERATOR_RECORD_MISSING_OPERATOR = ErrorTypes.MESSAGE(358, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类型“%s”的表达式“%s”在“%s”中未实现所需的运算符“{3}”。"));
public constant ErrorTypes.Message IMPORT_IN_COMPOSITE_NAME = ErrorTypes.MESSAGE(359, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("发现导入名称‘%s’，在查找复合名称‘%s’时。"));
public constant ErrorTypes.Message SHADOWED_ITERATOR = ErrorTypes.MESSAGE(360, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("此作用域中已声明名为‘%s’的迭代器。"));
public constant ErrorTypes.Message W_INVALID_ARGUMENT_TYPE_BRANCH_FIRST = ErrorTypes.MESSAGE(361, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("%s的第一个参数'%s'必须为A.R格式，其中A是连接器(connector)，R是过定类型/记录(over-determined type/record)。"));
public constant ErrorTypes.Message W_INVALID_ARGUMENT_TYPE_BRANCH_SECOND = ErrorTypes.MESSAGE(362, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("%s的第二个参数'%s'必须为A.R格式，其中A是连接器(connector)，R是过定类型/记录(over-determined type/record)。"));
public constant ErrorTypes.Message LIBRARY_WITHIN_WRONG_CASE = ErrorTypes.MESSAGE(363, ErrorTypes.GRAMMAR(), ErrorTypes.WARNING(),
  Gettext.gettext("预期该包包含语句%s，但实际得到的是%s。"));
public constant ErrorTypes.Message INVALID_FLAG_CONDITION = ErrorTypes.MESSAGE(364, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("标志%s被忽略：%s。"));
public constant ErrorTypes.Message EXPERIMENTAL_REQUIRED = ErrorTypes.MESSAGE(365, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s是实验性功能。"));
public constant ErrorTypes.Message INVALID_NUMBER_OF_DIMENSIONS_FOR_PROMOTE = ErrorTypes.MESSAGE(366, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("promote的第二个参数‘%s’不得小于第一个参数的维度数（%s）。"));
public constant ErrorTypes.Message PURE_FUNCTION_WITH_IMPURE_CALLS = ErrorTypes.MESSAGE(367, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("纯函数‘%s’包含对非纯函数‘%s’的调用。"));
public constant ErrorTypes.Message DISCRETE_REAL_UNDEFINED = ErrorTypes.MESSAGE(368, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("以下变量是离散的，但未出现在when语句的左侧：‘%s’。"));
public constant ErrorTypes.Message DER_OF_NONDIFFERENTIABLE_EXP = ErrorTypes.MESSAGE(369, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("der的参数‘%s’不可微。"));
public constant ErrorTypes.Message LOAD_MODEL_DIFFERENT_VERSIONS_WITHOUT_CONVERSION = ErrorTypes.MESSAGE(370, ErrorTypes.SCRIPTING(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("%s请求加载%s包（%s版本）。实际使用的是%s版本，该版本完全兼容。"));
// The following errors (371, 372, 373) are used by OMEdit. Do not change them.
public constant ErrorTypes.Message LOAD_MODEL_DIFFERENT_VERSIONS_WITH_CONVERSION = ErrorTypes.MESSAGE(371, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("%s请求加载%s包（%s版本）。实际使用的是%s版本，该版本声明仅在使用转换脚本的情况下才兼容。"));
public constant ErrorTypes.Message LOAD_MODEL_DIFFERENT_VERSIONS_OLDER = ErrorTypes.MESSAGE(372, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("请求加载%s包（%s版本）。实际使用的是%s版本，由于没有转换注释且%s版本比%s版本更旧，因此可能不兼容。"));
public constant ErrorTypes.Message LOAD_MODEL_DIFFERENT_VERSIONS_NEWER = ErrorTypes.MESSAGE(373, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("请求加载%s包（%s版本）。实际使用的是%s版本，此版本没有转换注释，但%s版本比%s版本更新。%s版本可能具备向后兼容性，但是无法验证。"));
public constant ErrorTypes.Message EQUATION_NOT_SOLVABLE_DIFFERENT_COUNT = ErrorTypes.MESSAGE(374, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("%s的大小为%s，但有%s个变量（%s）"));
public constant ErrorTypes.Message PARTIAL_COMPONENT_TYPE = ErrorTypes.MESSAGE(375, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("组件‘%s’具有部分类型‘%s’。"));
public constant ErrorTypes.Message PARTIAL_FUNCTION_CALL = ErrorTypes.MESSAGE(376, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("被调用的函数‘%s’是部分函数。"));
public constant ErrorTypes.Message TOO_MANY_TYPE_VARS_IN_CALL = ErrorTypes.MESSAGE(377, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("调用‘%s’时提供的类型变量过多。"));
public constant ErrorTypes.Message BREAK_OUTSIDE_LOOP = ErrorTypes.MESSAGE(378, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("‘break’仅可在while或for循环中使用。"));
public constant ErrorTypes.Message TOP_LEVEL_OUTER = ErrorTypes.MESSAGE(379, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("由于顶级outer元素‘%s’，模型无法实例化，仅可作为仿真模型的一部分使用。"));
public constant ErrorTypes.Message MISSING_INNER_NAME_CONFLICT = ErrorTypes.MESSAGE(380, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("未找到outer元素‘%s’对应的inner声明，且由于该名称已存在声明，无法自动生成。"));
public constant ErrorTypes.Message TOP_LEVEL_INPUT_WITH_BINDING = ErrorTypes.MESSAGE(381, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("顶层输入变量‘%s’已经存在绑定方程，将无法作为模型的输入端口使用。"));
public constant ErrorTypes.Message NON_DISCRETE_WHEN_CONDITION = ErrorTypes.MESSAGE(382, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("When条件‘%s’不是离散时间表达式。"));
public constant ErrorTypes.Message CYCLIC_FUNCTION_COMPONENTS = ErrorTypes.MESSAGE(383, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("发现循环依赖的函数组件：%s"));
public constant ErrorTypes.Message EXTERNAL_FUNCTION_NOT_FOUND = ErrorTypes.MESSAGE(384, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("在任何给定的共享库中均未找到外部函数‘%s’：\n%s"));
public constant ErrorTypes.Message INVALID_CONVERSION_RULE = ErrorTypes.MESSAGE(385, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("无效的转换规则‘%s’。"));
public constant ErrorTypes.Message CONVERSION_MESSAGE = ErrorTypes.MESSAGE(386, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("%s"));
public constant ErrorTypes.Message CONVERSION_MISMATCHED_PLACEHOLDER = ErrorTypes.MESSAGE(387, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("转换修饰符‘%s’中的%不匹配。"));
public constant ErrorTypes.Message CONVERSION_MISSING_PLACEHOLDER_VALUE = ErrorTypes.MESSAGE(388, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("未找到占位符‘%s’的替换值。"));
public constant ErrorTypes.Message UNSUPPORTED_RECORD_REORDERING = ErrorTypes.MESSAGE(389, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("‘%s’的记录构造函数需要重新排序局部字段以按正确顺序初始化，但尚不支持此功能。"));
public constant ErrorTypes.Message FUNCTION_INVALID_OUTPUTS_FOR_INVERSE = ErrorTypes.MESSAGE(390, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("‘%s’的 inverse 注释无效，仅具有只有一个输出的函数可具有 inverse。"));
public constant ErrorTypes.Message NOTIFY_IMPLICIT_LOAD = ErrorTypes.MESSAGE(391, ErrorTypes.SCRIPTING(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("由于usage，自动加载包%s %s。"));
public constant ErrorTypes.Message CONVERSION_MISSING_USES = ErrorTypes.MESSAGE(392, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("无法转换‘%s’，因为它没有针对‘%s’的uses注释。"));
public constant ErrorTypes.Message CONVERSION_NO_COMPATIBLE_SCRIPT_FOUND = ErrorTypes.MESSAGE(393, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("未找到从%s %s转换到%s的兼容转换脚本。"));

public constant Gettext.TranslatableContent FUNCTION_CALL_EXPRESSION = Gettext.gettext("函数调用表达式");
public constant ErrorTypes.Message FUNCTION_ARGUMENT_MUST_BE = ErrorTypes.MESSAGE(394, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("‘%s’的参数必须是%s。"));
public constant ErrorTypes.Message UNEXPECTED_COMPONENT_IN_COMPOSITE_NAME = ErrorTypes.MESSAGE(395, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("发现组件‘%s’，在复合名称‘%s’中，期望是类。"));
public constant ErrorTypes.Message NF_MODIFY_PROTECTED = ErrorTypes.MESSAGE(396, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("受保护元素‘%s’不能被修改，检测到‘%s’。"));
public constant ErrorTypes.Message PROTECTED_TRANSITION_FAILURE = ErrorTypes.MESSAGE(397, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s中不允许受保护部分。"));
public constant ErrorTypes.Message DEPRECATED_TRANSITION_FAILURE = ErrorTypes.MESSAGE(398, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("%s在%s中已弃用。"));
public constant ErrorTypes.Message INITIAL_ALGORITHM_TRANSITION_FAILURE = ErrorTypes.MESSAGE(399, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s中不允许初始算法部分。"));
public constant ErrorTypes.Message INVALID_SPECIALIZATION_FOR_BINDING_EQUATION = ErrorTypes.MESSAGE(400, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("组件‘%s’，由于类特化‘%s’，不能具有绑定方程。"));
public constant ErrorTypes.Message INVALID_SPECIALIZATION_IN_ASSIGNMENT = ErrorTypes.MESSAGE(401, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("组件‘%s’，由于类特化‘%s’，不能赋值。"));
public constant ErrorTypes.Message NF_PDE_NOT_IMPLEMENTED = ErrorTypes.MESSAGE(402, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("不支持的功能！"));
public constant ErrorTypes.Message NON_CONSTANT_IN_ENCLOSING_SCOPE = ErrorTypes.MESSAGE(403, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("在封闭作用域中发现组件‘%s’，但它不是常量。"));
public constant ErrorTypes.Message PARTIAL_DERIVATIVE_INPUT_NOT_FOUND = ErrorTypes.MESSAGE(404, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("包含的‘%s’，‘%s’偏导数中，不是函数的输入参数。"));
public constant ErrorTypes.Message PARTIAL_DERIVATIVE_INPUT_INVALID_TYPE = ErrorTypes.MESSAGE(405, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("包含的‘%s’，‘%s’偏导数中，不是函数的标量实数(scalar Real)输入参数。"));
public constant ErrorTypes.Message CONNECT_TYPE_MISMATCH = ErrorTypes.MESSAGE(406, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("connect(%s, %s)中的连接器类型不兼容。"));
public constant ErrorTypes.Message UNSPECIFIED_ENUM_COMPONENT = ErrorTypes.MESSAGE(407, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("组件‘%s’具有未指定的枚举类型（enumeration(:)）。"));
public constant ErrorTypes.Message ELEMENT_REPLACEABLE_NOT_ALLOWED = ErrorTypes.MESSAGE(408, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("‘%s’是不可替换的。"));
public constant ErrorTypes.Message INVALID_NEGATIVE_POW = ErrorTypes.MESSAGE(409, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无效运算%s ^ %s，当底数为负数时，指数必须是整数。"));
public constant ErrorTypes.Message DEPRECATED_EXPRESSION = ErrorTypes.MESSAGE(411, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("‘%s’已弃用，请改用‘%s’。"));
public constant ErrorTypes.Message UNKNOWN_ANNOTATION_VALUE = ErrorTypes.MESSAGE(412, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("未知值‘%s’，注释‘%s’中。"));
public constant ErrorTypes.Message NON_FIXED_CONSTANT = ErrorTypes.MESSAGE(413, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("常量‘%s’必须设为固定的，但当前配置为‘fixed = false’（未固定）"));
public constant ErrorTypes.Message CONFLICTING_INHERITED_ANNOTATIONS = ErrorTypes.MESSAGE(414, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("继承的‘%s’（类‘%s’中）注释存在冲突：\n  来自‘extends %s’的%s\n  来自‘extends %s’的%s"));
public constant ErrorTypes.Message ASSIGN_ITERATOR_ERROR = ErrorTypes.MESSAGE(415, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("给迭代器‘%s’赋值。"));
public constant ErrorTypes.Message INVALID_CONNECTOR_VARIABILITY = ErrorTypes.MESSAGE(416, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("Invalid variability %s on connector '%s'."));
public constant ErrorTypes.Message NON_BREAKABLE_ELEMENT = ErrorTypes.MESSAGE(417, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("Invalid use of break on non-component '%s'."));
public constant ErrorTypes.Message NON_BREAKABLE_COMPONENT = ErrorTypes.MESSAGE(418, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("Invalid use of break on component '%s', component must be a model, block, or connector."));
public constant ErrorTypes.Message UNMATCHED_BREAK_CONNECT = ErrorTypes.MESSAGE(419, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("No matching element found for 'break connect(%s, %s)'."));

public constant ErrorTypes.Message INITIALIZATION_NOT_FULLY_SPECIFIED = ErrorTypes.MESSAGE(496, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("初始条件未完全指定。%s。"));
public constant ErrorTypes.Message INITIALIZATION_OVER_SPECIFIED = ErrorTypes.MESSAGE(497, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("初始条件过度指定。%s。"));
public constant ErrorTypes.Message INITIALIZATION_ITERATION_VARIABLES = ErrorTypes.MESSAGE(498, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("在%s中发现具有默认0初始属性的非线性迭代变量。%s。"));
public constant ErrorTypes.Message UNBOUND_PARAMETER_WITH_START_VALUE_WARNING = ErrorTypes.MESSAGE(499, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("参数%s无值，且在初始化期间固定（fixed:true），使用可用的初始值（start:%s）作为默认值。"));
public constant ErrorTypes.Message UNBOUND_PARAMETER_ERROR = ErrorTypes.MESSAGE(500, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("参数%s既无值也无初始值，且在初始化期间固定（fixed:true）。"));
public constant ErrorTypes.Message BUILTIN_FUNCTION_PRODUCT_HAS_SCALAR_PARAMETER = ErrorTypes.MESSAGE(502, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("函数\"product\"%s（在组件%s中）以标量作为参数。"));
public constant ErrorTypes.Message SETTING_FIXED_ATTRIBUTE = ErrorTypes.MESSAGE(503, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("使用过定求解器进行初始化。将以下变量的fixed设为false：%s。"));
public constant ErrorTypes.Message FAILED_TO_EVALUATE_FUNCTION = ErrorTypes.MESSAGE(506, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("求解函数失败：%s。"));
public constant ErrorTypes.Message WARNING_RELATION_ON_REAL = ErrorTypes.MESSAGE(509, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("在关系%s中，实数（Real）类型的%s仅允许在函数内部使用。"));
public constant ErrorTypes.Message OUTER_MODIFICATION = ErrorTypes.MESSAGE(512, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("忽略outer元素%s上的修改。"));
public constant ErrorTypes.Message DERIVATIVE_NON_REAL = ErrorTypes.MESSAGE(514, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("der的参数‘%s’类型%s非法，必须是Real的子类型。"));
public constant ErrorTypes.Message UNUSED_MODIFIER = ErrorTypes.MESSAGE(515, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("在修饰符%s中。"));
public constant ErrorTypes.Message MULTIPLE_MODIFIER = ErrorTypes.MESSAGE(516, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("同一作用域中元素%s有多个修饰符。"));
public constant ErrorTypes.Message INCONSISTENT_UNITS = ErrorTypes.MESSAGE(517, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("在项%s中，单位系统前后不一致，分别与单位%s和%s不兼容。"));
public constant ErrorTypes.Message CONSISTENT_UNITS = ErrorTypes.MESSAGE(518, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("单位系统一致。"));
public constant ErrorTypes.Message INCOMPLETE_UNITS = ErrorTypes.MESSAGE(519, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("单位系统不完整。请向模型补充单位信息，例如使用SIunits包中的类型进行定义。"));
public constant ErrorTypes.Message INVALID_UNIT = ErrorTypes.MESSAGE(520, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("无效的单位表达式‘%s’。"));

public constant ErrorTypes.Message ASSIGN_RHS_ELABORATION = ErrorTypes.MESSAGE(521, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("展开%s的右侧失败。"));
public constant ErrorTypes.Message FAILED_TO_EVALUATE_EXPRESSION = ErrorTypes.MESSAGE(522, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无法计算表达式：%s"));
public constant ErrorTypes.Message WARNING_JACOBIAN_EQUATION_SOLVE = ErrorTypes.MESSAGE(523, ErrorTypes.SYMBOLIC(), ErrorTypes.WARNING(),
  Gettext.gettext("Jacobian方程%s无法正确求解%s。假设%s=0。"));
public constant ErrorTypes.Message SIMPLIFICATION_COMPLEXITY = ErrorTypes.MESSAGE(523, ErrorTypes.SYMBOLIC(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("简化产生的复杂度（%s）高于原始复杂度（%s）。本次简化过程为：%s => %s。"));
public constant ErrorTypes.Message ITERATOR_NON_ARRAY = ErrorTypes.MESSAGE(524, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("迭代器%s的类型为%s，但期望是一维数组表达式。"));
public constant ErrorTypes.Message INST_INVALID_RESTRICTION = ErrorTypes.MESSAGE(525, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无法实例化%s模型，由于类的特化类型为%s。"));
public constant ErrorTypes.Message INST_NON_LOADED = ErrorTypes.MESSAGE(526, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("库%s未加载，但被模型%s标记为使用。"));
public constant ErrorTypes.Message RECURSION_DEPTH_REACHED = ErrorTypes.MESSAGE(527, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("达到最大递归深度%s，可能由于相互递归。当前作用域：%s。"));
public constant ErrorTypes.Message DERIVATIVE_INPUT = ErrorTypes.MESSAGE(528, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("模型需要以下所列部分输入的导数：\n%s"));
public constant ErrorTypes.Message UTF8_COMMAND_LINE_ARGS = ErrorTypes.MESSAGE(529, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("编译器收到的命令行参数不是UTF-8编码的，将中止当前执行。"));
public constant ErrorTypes.Message PACKAGE_ORDER_FILE_NOT_COMPLETE = ErrorTypes.MESSAGE(530, ErrorTypes.GRAMMAR(), ErrorTypes.WARNING(),
  Gettext.gettext("package.order文件未列出其目录中存在的所有.mo文件和目录（包含package.mo）。\n缺失的名称为：\n\t%s"));
public constant ErrorTypes.Message REINIT_IN_WHEN_INITIAL = ErrorTypes.MESSAGE(531, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("不允许在条件为initial()的when中使用reinit。请改用赋值或等式方程。"));
public constant ErrorTypes.Message MISSING_INNER_CLASS = ErrorTypes.MESSAGE(532, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("在类%s中，未找到与声明为‘%s’对应的‘inner’声明，将仅考虑‘outer’类声明，继续执行展平操作。"));
public constant ErrorTypes.Message RECURSION_DEPTH_WARNING = ErrorTypes.MESSAGE(533, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("达到最大递归深度%s，在计算表达式%s作用域%s中。翻译可能仍会成功，但建议修复此问题。"));
public constant ErrorTypes.Message RECURSION_DEPTH_DERIVED = ErrorTypes.MESSAGE(534, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("实例化派生类时达到最大递归深度。当前类%s在作用域%s中。"));
public constant ErrorTypes.Message EVAL_EXTERNAL_OBJECT_CONSTRUCTOR = ErrorTypes.MESSAGE(535, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("要求所有外部对象的输入参数必须能在初始化前完成求值，以避免异常的运行时错误，但%s是一个变量无法提前求值。"));
public constant ErrorTypes.Message CLASS_ANNOTATION_DOES_NOT_EXIST = ErrorTypes.MESSAGE(536, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("未找到类注释%s，在类%s中。"));
public constant ErrorTypes.Message SEPARATE_COMPILATION_PACKAGE_FAILED = ErrorTypes.MESSAGE(537, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("编译包%s中的所有函数失败。"));
public constant ErrorTypes.Message INVALID_ARRAY_DIM_IN_SCALAR_OP = ErrorTypes.MESSAGE(538, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("运算符scalar要求所有维度均为1，但输入的类型为%s，不符合维度要求。"));
public constant ErrorTypes.Message NON_STANDARD_OPERATOR_CLASS_DIRECTORY = ErrorTypes.MESSAGE(539, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("classDirectory()是一个非标准运算符，在被添加到语言规范之前已被Modelica.Utilities.Files.loadResource(uri)替代。"));
public constant ErrorTypes.Message PACKAGE_DUPLICATE_CHILDREN = ErrorTypes.MESSAGE(540, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("同一个类在多个文件中定义：%s。"));
public constant ErrorTypes.Message INTEGER_ENUMERATION_CONVERSION_WARNING = ErrorTypes.MESSAGE(541, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("整数（%s）转换为枚举类型（%s）不是标准的Modelica语法，请改用枚举常量（%s）。"));
public constant ErrorTypes.Message INTEGER_ENUMERATION_OUT_OF_RANGE = ErrorTypes.MESSAGE(542, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("整数到%s（枚举类型）的转换失败，原因是整数%s超出了枚举常量对应值的范围（1，...，%s）。"));
public constant ErrorTypes.Message INTEGER_TO_UNKNOWN_ENUMERATION = ErrorTypes.MESSAGE(543, ErrorTypes.TRANSLATION(), ErrorTypes.INTERNAL(),
  Gettext.gettext("整数（%s）到枚举的转换失败，因为缺少枚举类型的信息。"));
public constant ErrorTypes.Message NORETCALL_INVALID_EXP = ErrorTypes.MESSAGE(544, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("表达式%s不是有效的语句——仅允许函数调用。"));
public constant ErrorTypes.Message INVALID_FLAG_TYPE_STRINGS = ErrorTypes.MESSAGE(545, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("标志%s的类型无效，期望%s，但实际得到%s。"));
public constant ErrorTypes.Message FUNCTION_RETURN_EXT_OBJ = ErrorTypes.MESSAGE(546, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("函数%s返回外部对象，但唯一允许返回此对象的函数是%s。"));
public constant ErrorTypes.Message NON_STANDARD_OPERATOR = ErrorTypes.MESSAGE(547, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("使用非标准运算符（Modelica规范中未指定）：%s。功能可能部分支持，但不保证可用。"));
public constant ErrorTypes.Message CONNECT_ARRAY_SIZE_ZERO = ErrorTypes.MESSAGE(548, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("忽略大小为零的数组组件连接：%s和%s。"));
public constant ErrorTypes.Message ILLEGAL_RECORD_COMPONENT = ErrorTypes.MESSAGE(549, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("忽略记录组件：\n%s构建记录构造函数时。记录仅允许包含基本类型组件、基本类型数组或其他记录。"));
public constant ErrorTypes.Message EQ_WITHOUT_TIME_DEP_VARS = ErrorTypes.MESSAGE(550, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("发现不含时变变量的方程：%s"));
public constant ErrorTypes.Message OVERCONSTRAINED_OPERATOR_SIZE_ZERO = ErrorTypes.MESSAGE(551, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("忽略对大小为零的数组元素应用过约束运算符的操作：%s。"));
public constant ErrorTypes.Message OVERCONSTRAINED_OPERATOR_SIZE_ZERO_RETURN_FALSE = ErrorTypes.MESSAGE(552, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("对大小为零的数组元素应用过约束运算符时，返回false：%s。"));
public constant ErrorTypes.Message MISMATCHING_INTERFACE_TYPE = ErrorTypes.MESSAGE(553, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("注释__OpenModelica_Interface的类型不兼容。得到接口类型‘%s’，期望与‘%s’兼容的类型。"));
public constant ErrorTypes.Message MISSING_INTERFACE_TYPE = ErrorTypes.MESSAGE(554, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("注释__OpenModelica_Interface缺失或字符串不在输入列表中。"));
public constant ErrorTypes.Message CLASS_NOT_FOUND = ErrorTypes.MESSAGE(555, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("未找到类%s，在类%s内部。"));
public constant ErrorTypes.Message NOTIFY_LOAD_MODEL_FAILED = ErrorTypes.MESSAGE(556, ErrorTypes.SCRIPTING(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("已经跳过加载包%s %s，uses注释可能有误。"));
public constant ErrorTypes.Message ROOT_USER_INTERACTIVE = ErrorTypes.MESSAGE(557, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("You are trying to run OpenModelica as a server using the root user.\nThis is a very bad idea:\n* The socket interface does not authenticate the user.\n* OpenModelica allows execution of arbitrary commands."));
public constant ErrorTypes.Message USES_MISSING_VERSION = ErrorTypes.MESSAGE(558, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("Uses-annotation is missing version for library %s. Assuming the tool-specific version=\"default\"."));
public constant ErrorTypes.Message CLOCK_PREFIX_ERROR = ErrorTypes.MESSAGE(559, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("时钟变量不能使用flow、stream、discrete、parameter或constant前缀声明。"));
public constant ErrorTypes.Message DEFAULT_CLOCK_USED = ErrorTypes.MESSAGE(560, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("使用默认推断时钟。"));
public constant ErrorTypes.Message CONT_CLOCKED_PARTITION_CONFLICT_VAR = ErrorTypes.MESSAGE(561, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("变量%s属于时钟分区和连续分区。"));
public constant ErrorTypes.Message ELSE_WHEN_CLOCK = ErrorTypes.MESSAGE(562, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("时钟when方程不能包含elsewhen部分。"));
public constant ErrorTypes.Message REINIT_NOT_IN_WHEN = ErrorTypes.MESSAGE(563, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("运算符reinit仅可用于when方程的主体中。"));
public constant ErrorTypes.Message NESTED_CLOCKED_WHEN = ErrorTypes.MESSAGE(564, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("不允许嵌套时钟when语句。"));
public constant ErrorTypes.Message CLOCKED_WHEN_BRANCH = ErrorTypes.MESSAGE(565, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("when方程中的时钟when分支。"));
public constant ErrorTypes.Message CLOCKED_WHEN_IN_WHEN_EQ = ErrorTypes.MESSAGE(566, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("when方程主体内部的时钟when方程。"));
public constant ErrorTypes.Message CONT_CLOCKED_PARTITION_CONFLICT_EQ = ErrorTypes.MESSAGE(567, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("方程属于时钟分区和连续分区。"));
public constant ErrorTypes.Message CLOCK_SOLVERMETHOD = ErrorTypes.MESSAGE(568, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("应用时钟求解方法%s替代指定的%s。支持的方法：ImplicitEuler、SemiImplicitEuler、ExplicitEuler和ImplicitTrapezoid。"));
public constant ErrorTypes.Message INVALID_CLOCK_EQUATION = ErrorTypes.MESSAGE(569, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("时钟方程形式无效"));
public constant ErrorTypes.Message SUBCLOCK_CONFLICT = ErrorTypes.MESSAGE(570, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("分区具有不同的子时钟%s（%s）和（%s）。"));
public constant ErrorTypes.Message CLOCK_CONFLICT = ErrorTypes.MESSAGE(571, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("分区具有不同的基准时钟。"));
public constant ErrorTypes.Message EXEC_STAT = ErrorTypes.MESSAGE(572, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("%s的性能：时间%s/%s，分配：%s / %s，释放：%s / %s"));
public constant ErrorTypes.Message EXEC_STAT_GC = ErrorTypes.MESSAGE(573, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("%s的性能：时间%s/%s，垃圾回收统计：%s"));
public constant ErrorTypes.Message MAX_TEARING_SIZE = ErrorTypes.MESSAGE(574, ErrorTypes.SYMBOLIC(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("强组件%s的撕裂被跳过，因为系统大小%s超过了%s系统撕裂的最大系统大小（%s）。"));
public constant ErrorTypes.Message NO_TEARING_FOR_COMPONENT = ErrorTypes.MESSAGE(575, ErrorTypes.SYMBOLIC(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("强组件%s的撕裂被跳过。"));
public constant ErrorTypes.Message WRONG_VALUE_OF_ARG = ErrorTypes.MESSAGE(576, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s的参数值错误：%s = %s %s。"));
public constant ErrorTypes.Message USER_DEFINED_TEARING_ERROR = ErrorTypes.MESSAGE(577, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("用户自定义撕裂（tearing）使用错误：%s，请确保按照标志描述中的说明使用用户自定义撕裂功能。"));
public constant ErrorTypes.Message USER_TEARING_VARS = ErrorTypes.MESSAGE(578, ErrorTypes.SYMBOLIC(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("用户为强组件%s（DAE类型：%s）选择了以下迭代变量：\n%s"));
public constant ErrorTypes.Message CLASS_EXTENDS_TARGET_NOT_FOUND = ErrorTypes.MESSAGE(579, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("类通过extends %s指向的基类，未在继承的类中找到。"));
public constant ErrorTypes.Message ASSIGN_PARAM_FIXED_ERROR = ErrorTypes.MESSAGE(580, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("尝试给参数组件%s(fixed:true)赋值：%s := %s"));
public constant ErrorTypes.Message EQN_NO_SPACE_TO_SOLVE = ErrorTypes.MESSAGE(581, ErrorTypes.SYMBOLIC(), ErrorTypes.WARNING(),
  Gettext.gettext("方程%s（size：%s）的%s不足以求解足够多的变量。\n  剩余未求解变量：%s\n  已求解变量：%s\n  用于求解这些变量的方程：%s"));
public constant ErrorTypes.Message VAR_NO_REMAINING_EQN = ErrorTypes.MESSAGE(582, ErrorTypes.SYMBOLIC(), ErrorTypes.WARNING(),
  Gettext.gettext("变量%s没有可用于求解的剩余方程，原始方程为：%s"));
public constant ErrorTypes.Message MOVING_PARAMETER_BINDING_TO_INITIAL_EQ_SECTION = ErrorTypes.MESSAGE(583, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("将绑定关系移至初始方程段，并将%s的fixed属性设为false。"));
public constant ErrorTypes.Message MIXED_DETERMINED = ErrorTypes.MESSAGE(584, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("给定系统的初始化问题为混合确定型。该问题同时存在欠定和过定情况，且混合确定指数过高。[指数 > %s]，请考虑更改一些初始方程、固定变量和初始值。"));
public constant ErrorTypes.Message STACK_OVERFLOW_DETAILED = ErrorTypes.MESSAGE(585, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("计算%s时发生栈溢出：\n%s"));
public constant ErrorTypes.Message NF_VECTOR_INVALID_DIMENSIONS = ErrorTypes.MESSAGE(586, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("维度%s无效（在%s中），最多只能有一个维度的大小大于1。"));
public constant ErrorTypes.Message NF_ARRAY_TYPE_MISMATCH = ErrorTypes.MESSAGE(587, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("数组类型不匹配。参数%s（%s）的类型为%s，而之前参数的类型为%s。"));
public constant ErrorTypes.Message NF_DIFFERENT_NUM_DIM_IN_ARGUMENTS = ErrorTypes.MESSAGE(588, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("参数维度数量不同（%s），在%s中。"));
public constant ErrorTypes.Message NF_CAT_WRONG_DIMENSION = ErrorTypes.MESSAGE(589, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("cat的第一个参数表示其他参数中的现有维度（1..%s），但实际得到维度%s。"));
public constant ErrorTypes.Message NF_CAT_FIRST_ARG_EVAL = ErrorTypes.MESSAGE(590, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("cat的第一个参数必须可在编译时求值。表达式%s具有可变性%s。"));
public constant ErrorTypes.Message COMMA_OPERATOR_DIFFERENT_SIZES = ErrorTypes.MESSAGE(591, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("连接逗号运算符的参数在第一维度上的大小不同：%s的维度为%s，%s的维度为%s。"));
public constant ErrorTypes.Message NON_STATE_STATESELECT_ALWAYS = ErrorTypes.MESSAGE(592, ErrorTypes.SYMBOLIC(), ErrorTypes.WARNING(),
  Gettext.gettext("变量%s具有属性stateSelect=StateSelect.always，但无法被选为状态变量。"));
public constant ErrorTypes.Message STATE_STATESELECT_NEVER = ErrorTypes.MESSAGE(593, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("变量%s具有属性stateSelect=StateSelect.never，但被选为了状态变量。"));
public constant ErrorTypes.Message FUNCTION_HIGHER_VARIABILITY_BINDING = ErrorTypes.MESSAGE(594, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("的组件‘%s’可变性为%s其绑定关系%s具有更高的可变性%s"));
public constant ErrorTypes.Message OCG_MISSING_BRANCH = ErrorTypes.MESSAGE(595, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("Connections.rooted(%s)要求图中存在且仅存在一条涉及%s的Connections.branch(%s, B.R)语句，但在图中未找到。"));
public constant ErrorTypes.Message UNBOUND_PARAMETER_EVALUATE_TRUE = ErrorTypes.MESSAGE(596, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("参数%s带有annotation(Evaluate:true)注解，但未设置绑定关系。"));
public constant ErrorTypes.Message FMI_URI_RESOLVE = ErrorTypes.MESSAGE(597, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("编译时无法解析统一资源标识（URI）%s；将所有已经加载的包复制到FMU中。"));
public constant ErrorTypes.Message PATTERN_MIXED_POS_NAMED = ErrorTypes.MESSAGE(598, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("调用%s时包含了位置参数和命名参数的混合使用。"));
public constant ErrorTypes.Message STATE_STATESELECT_NEVER_FORCED = ErrorTypes.MESSAGE(599, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("以下变量具有stateSelect=StateSelect.never属性，但无法被静态选择。%s"));
public constant ErrorTypes.Message STATE_STATESELECT_PREFER_REVERT = ErrorTypes.MESSAGE(600, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("对于以下带有stateSelect=StateSelect.prefer属性的变量，部分方程无法进行微分运算。%s"));
public constant ErrorTypes.Message ERROR_PKG_NOT_IDENT = ErrorTypes.MESSAGE(601, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("包管理器仅接受简单标识符（%s中包含点）。"));
public constant ErrorTypes.Message ERROR_PKG_NOT_FOUND_VERSION = ErrorTypes.MESSAGE(602, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("包索引中没有提供包%s（版本%s）条目。可用版本如下：\n%s"));
public constant ErrorTypes.Message ERROR_PKG_NOT_EXACT_MATCH = ErrorTypes.MESSAGE(603, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("包索引中没有的包%s（版本%s）条目。有其他版本声称兼容：%s。"));
public constant ErrorTypes.Message ERROR_PKG_INDEX_NOT_ON_PATH = ErrorTypes.MESSAGE(604, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("MODELICAPATH（%s）不包含%s，因此无法使用包索引。"));
public constant ErrorTypes.Message ERROR_PKG_INDEX_NOT_FOUND = ErrorTypes.MESSAGE(605, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("包索引不存在：%s。"));
public constant ErrorTypes.Message ERROR_PKG_INDEX_NOT_PARSED = ErrorTypes.MESSAGE(606, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("无法解析包索引%s。"));
public constant ErrorTypes.Message ERROR_PKG_INDEX_FAILED_DOWNLOAD = ErrorTypes.MESSAGE(607, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("无法将包索引%s下载到文件%s。"));
public constant ErrorTypes.Message NOTIFY_PKG_INDEX_DOWNLOAD = ErrorTypes.MESSAGE(608, ErrorTypes.SCRIPTING(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("从URL %s下载了包索引。"));
public constant ErrorTypes.Message NOTIFY_PKG_INSTALL_DONE = ErrorTypes.MESSAGE(609, ErrorTypes.SCRIPTING(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("包安装成功（SHA %s）。"));
public constant ErrorTypes.Message NOTIFY_PKG_UPGRADE_DONE = ErrorTypes.MESSAGE(609, ErrorTypes.SCRIPTING(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("包升级成功（升级到SHA %s,从%s）。"));
public constant ErrorTypes.Message ERROR_PKG_INSTALL_NO_PACKAGE_MO = ErrorTypes.MESSAGE(611, ErrorTypes.SCRIPTING(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("提取%s后，%s不存在。正在移除失败的安装。"));
public constant ErrorTypes.Message WARNING_PKG_CONFLICTING_VERSIONS = ErrorTypes.MESSAGE(612, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("加载包%s时出现版本冲突：需安装版本%s，但另一个包需要使用版本%s，而该版本未包含在当前待安装的版本中。"));
public constant ErrorTypes.Message NOTIFY_PKG_NO_INSTALL = ErrorTypes.MESSAGE(613, ErrorTypes.SCRIPTING(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("%s %s将不会安装，因为已安装版本%s。"));
public constant ErrorTypes.Message DEPRECATED_FLAG = ErrorTypes.MESSAGE(614, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("标志‘%s’已弃用。请改用‘%s’。"));
public constant ErrorTypes.Message UNKNOWN_ERROR_INST_FUNCTION = ErrorTypes.MESSAGE(615, ErrorTypes.TRANSLATION(), ErrorTypes.INTERNAL(),
  Gettext.gettext("实例化函数时发生未知错误：%s。"));
public constant ErrorTypes.Message NOTIFY_INITIALIZING_USER_LIBRARIES = ErrorTypes.MESSAGE(616, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("找到缓存的库，将安装到%s中。"));
public constant ErrorTypes.Message NOTIFY_PKG_ALREADY_INSTALLED = ErrorTypes.MESSAGE(617, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("%s %s已安装，正在跳过。"));
public constant ErrorTypes.Message REINIT_IN_ALGORITHM = ErrorTypes.MESSAGE(618, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("运算符reinit不能在算法部分使用。"));
public constant ErrorTypes.Message HIDE_RESULT_NOT_EVALUATED = ErrorTypes.MESSAGE(619, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("Ignoring the hideResult annotation on '%s' which could not be evaluated, probably due to missing annotation(Evaluate=true)."));

public constant ErrorTypes.Message MATCH_SHADOWING = ErrorTypes.MESSAGE(5001, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("局部变量‘%s’遮蔽了另一个变量。"));
public constant ErrorTypes.Message META_POLYMORPHIC = ErrorTypes.MESSAGE(5002, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s使用了无效的subtypeof语法。仅支持subtypeof Any。"));
public constant ErrorTypes.Message META_FUNCTION_TYPE_NO_PARTIAL_PREFIX = ErrorTypes.MESSAGE(5003, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("%s被用作函数引用，但未指定partial前缀。"));
public constant ErrorTypes.Message META_MATCH_EQUATION_FORBIDDEN = ErrorTypes.MESSAGE(5004, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("匹配表达式方程段禁止使用%s方程。"));
public constant ErrorTypes.Message META_UNIONTYPE_ALIAS_MODS = ErrorTypes.MESSAGE(5005, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("联合类型（Uniontype）%s生成不正确。一个可能的原因是进行了不允许的修改操作。"));
public constant ErrorTypes.Message META_COMPLEX_TYPE_MOD = ErrorTypes.MESSAGE(5006, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("MetaModelica复杂类型不能有修饰符。"));
public constant ErrorTypes.Message META_CEVAL_FUNCTION_REFERENCE = ErrorTypes.MESSAGE(5008, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无法计算函数指针（得到的是%s）。"));
public constant ErrorTypes.Message NON_INSTANTIATED_FUNCTION = ErrorTypes.MESSAGE(5009, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("尝试使用函数%s，但它未被实例化。"));
public constant ErrorTypes.Message META_UNSOLVED_POLYMORPHIC_BINDINGS = ErrorTypes.MESSAGE(5010, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无法解析对%s的函数调用中的多态性问题\n  输入绑定：\n%s\n  已解析绑定：\n%s\n  未解析绑定：\n%s"));
public constant ErrorTypes.Message META_RECORD_FOUND_FAILURE = ErrorTypes.MESSAGE(5011, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("在记录构造函数%s中：%s"));
public constant ErrorTypes.Message META_INVALID_PATTERN = ErrorTypes.MESSAGE(5012, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无效的模式：%s"));
public constant ErrorTypes.Message META_MATCH_GENERAL_FAILURE = ErrorTypes.MESSAGE(5014, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("细化匹配表达式%s失败"));
public constant ErrorTypes.Message META_CONS_TYPE_MATCH = ErrorTypes.MESSAGE(5015, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无法匹配cons表达式%s的类型。头部类型为%s，尾部类型为%s。"));
public constant ErrorTypes.Message META_NONE_CREF = ErrorTypes.MESSAGE(5017, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("NONE不是合法语法。请改用NONE()。"));
public constant ErrorTypes.Message META_INVALID_PATTERN_NAMED_FIELD = ErrorTypes.MESSAGE(5018, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无效的命名字段：%s。有效的字段名称：%s。"));
public constant ErrorTypes.Message META_INVALID_LOCAL_ELEMENT = ErrorTypes.MESSAGE(5019, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("局部声明中仅允许无方向的组件，实际得到的是：%s"));
public constant ErrorTypes.Message META_INVALID_COMPLEX_TYPE = ErrorTypes.MESSAGE(5020, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无效的复杂类型名称：%s"));
public constant ErrorTypes.Message META_CONSTRUCTOR_NOT_PART_OF_UNIONTYPE = ErrorTypes.MESSAGE(5021, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("在模式%s中：%s不是联合类型%s的一部分"));
public constant ErrorTypes.Message META_TYPE_MISMATCH_PATTERN = ErrorTypes.MESSAGE(5022, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("模式%s中的类型不匹配\n表达式类型：\n  %s\n模式类型：\n  %s"));
public constant ErrorTypes.Message META_CONSTRUCTOR_NOT_RECORD = ErrorTypes.MESSAGE(5023, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("调用模式不是记录构造函数%s"));
public constant ErrorTypes.Message META_MATCHEXP_RESULT_TYPES = ErrorTypes.MESSAGE(5024, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("匹配表达式的结果类型不匹配：%s"));
public constant ErrorTypes.Message MATCHCONTINUE_TO_MATCH_OPTIMIZATION = ErrorTypes.MESSAGE(5025, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("此matchcontinue表达式没有重叠模式，应使用match而非matchcontinue。"));
public constant ErrorTypes.Message META_DEAD_CODE = ErrorTypes.MESSAGE(5026, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("死代码消除：%s。"));
public constant ErrorTypes.Message META_UNUSED_DECL = ErrorTypes.MESSAGE(5027, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("未使用的局部变量：%s。"));
public constant ErrorTypes.Message META_UNUSED_AS_BINDING = ErrorTypes.MESSAGE(5028, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("移除未使用的as绑定：%s。"));
public constant ErrorTypes.Message MATCH_TO_SWITCH_OPTIMIZATION = ErrorTypes.MESSAGE(5029, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("已将匹配表达式转换为%s类型的switch语句。"));
public constant ErrorTypes.Message REDUCTION_TYPE_ERROR = ErrorTypes.MESSAGE(5030, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("归约操作要求%s和%s的类型必须为%s，但实际得到的类型为：%s和%s。"));
public constant ErrorTypes.Message UNSUPPORTED_REDUCTION_TYPE = ErrorTypes.MESSAGE(5031, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("期望类型签名为('A,'B) => 'B的归约函数，但实际得到的是%s。"));
public constant ErrorTypes.Message FOUND_NON_NUMERIC_TYPES = ErrorTypes.MESSAGE(5032, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("运算符%s期望数值类型作为操作数，但得到‘%s和%s’。"));
public constant ErrorTypes.Message STRUCTURAL_PARAMETER_OR_CONSTANT_WITH_NO_BINDING = ErrorTypes.MESSAGE(5033, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("无法计算结构参数（或常量）：%s，该参数用于指定数组%s的维度。数组维度必须在编译时确定。"));
public constant ErrorTypes.Message META_UNUSED_ASSIGNMENT = ErrorTypes.MESSAGE(5034, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("移除未使用的赋值：%s。"));
public constant ErrorTypes.Message META_EMPTY_CALL_PATTERN = ErrorTypes.MESSAGE(5035, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("移除名为%s空调用模式参数。"));
public constant ErrorTypes.Message META_ALL_EMPTY = ErrorTypes.MESSAGE(5036, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("调用中的所有patterns均为空：%s。"));
public constant ErrorTypes.Message DUPLICATE_DEFINITION = ErrorTypes.MESSAGE(5037, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("同一个变量被定义两次：%s。"));
public constant ErrorTypes.Message PATTERN_VAR_NOT_VARIABLE = ErrorTypes.MESSAGE(5038, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("标识符必须指向局部变量或输出变量。变量%s属于%s类型。"));
public constant ErrorTypes.Message LIST_REVERSE_WRONG_ORDER = ErrorTypes.MESSAGE(5039, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.gettext("%1:=listAppend(%1, _) has the first argument in the \"wrong\" order.\n  It is very slow to keep appending a linked list (scales like O(N²)).\n  Consider building the list in the reverse order in order to improve performance (scales like O(N) even if you need to reverse a lot of lists). Use annotation __OpenModelica_DisableListAppendWarning=true to disable this message for a certain assignment."));
public constant ErrorTypes.Message IS_PRESENT_WRONG_SCOPE = ErrorTypes.MESSAGE(5040, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("isPresent需要从函数作用域调用，实际所处作用域为：%s。"));
public constant ErrorTypes.Message IS_PRESENT_WRONG_DIRECTION = ErrorTypes.MESSAGE(5041, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("isPresent需在输入或输出形参上调用。"));
public constant ErrorTypes.Message IS_PRESENT_INVALID_EXP = ErrorTypes.MESSAGE(5042, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("isPresent需在输入或输出形参上调用，但得到非标识符表达式：%s。"));
public constant ErrorTypes.Message METARECORD_WITH_TYPEVARS = ErrorTypes.MESSAGE(5043, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("联合类型（uniontype）中的记录类型不得包含类型变量，实际包含：%s，请将类型变量移至联合类型本身定义中。"));
public constant ErrorTypes.Message UNIONTYPE_MISSING_TYPEVARS = ErrorTypes.MESSAGE(5044, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("联合类型（uniontype）%s具有类型变量，但在声明中未给出。"));
public constant ErrorTypes.Message UNIONTYPE_WRONG_NUM_TYPEVARS = ErrorTypes.MESSAGE(5045, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("联合类型%s具有%s个类型变量，但得到%s个。"));
public constant ErrorTypes.Message SERIALIZED_SIZE = ErrorTypes.MESSAGE(5046, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("%s占用内存%s，其中%s为不包含垃圾回收开销的内存，%s为未启用字符串共享机制而额外消耗的内存。"));
public constant ErrorTypes.Message META_MATCH_CONSTANT = ErrorTypes.MESSAGE(5047, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("匹配输入%s是一个常量值。"));
public constant ErrorTypes.Message CONVERSION_MISSING_FROM_VERSION = ErrorTypes.MESSAGE(5048, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("转换注释缺少from-conversion的版本：%s。"));
public constant ErrorTypes.Message CONVERSION_UNKNOWN_ANNOTATION = ErrorTypes.MESSAGE(5049, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("转换注释包含未知元素：%s。"));
public constant ErrorTypes.Message CONVERSION_MISSING_NONE_FROM_VERSION = ErrorTypes.MESSAGE(5048, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("转换注释缺少noneFromVersion的版本：%s。"));
public constant ErrorTypes.Message UNPATCHED_MODELICA_SERVICES = ErrorTypes.MESSAGE(5049, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("This version of ModelicaServices does not appear to be patched for use with OpenModelica, consider using a version distributed by OpenModelica instead to avoid compatibility issues."));

public constant ErrorTypes.Message COMPILER_ERROR = ErrorTypes.MESSAGE(5999, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.notrans("%s"));
public constant ErrorTypes.Message COMPILER_WARNING = ErrorTypes.MESSAGE(6000, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.notrans("%s"));
public constant ErrorTypes.Message COMPILER_NOTIFICATION = ErrorTypes.MESSAGE(6001, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.notrans("%s"));
public constant ErrorTypes.Message COMPILER_NOTIFICATION_SCRIPTING = ErrorTypes.MESSAGE(6002, ErrorTypes.SCRIPTING(), ErrorTypes.NOTIFICATION(),
  Gettext.notrans("%s"));
public constant ErrorTypes.Message SUSAN_ERROR = ErrorTypes.MESSAGE(7000, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.notrans("%s"));
public constant ErrorTypes.Message TEMPLATE_ERROR = ErrorTypes.MESSAGE(7001, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("模板错误：%s。"));
public constant ErrorTypes.Message PARMODELICA_WARNING = ErrorTypes.MESSAGE(7004, ErrorTypes.TRANSLATION(), ErrorTypes.WARNING(),
  Gettext.notrans("ParModelica: %s."));
public constant ErrorTypes.Message PARMODELICA_ERROR = ErrorTypes.MESSAGE(7005, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.notrans("ParModelica: %s."));
public constant ErrorTypes.Message OPTIMICA_ERROR = ErrorTypes.MESSAGE(7006, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.notrans("Optimica: %s."));
public constant ErrorTypes.Message FILE_NOT_FOUND_ERROR = ErrorTypes.MESSAGE(7007, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("文件未找到：%s。"));
public constant ErrorTypes.Message UNKNOWN_FMU_VERSION = ErrorTypes.MESSAGE(7008, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("未知FMU版本%s。仅支持1.0和2.0版本。"));
public constant ErrorTypes.Message UNKNOWN_FMU_TYPE = ErrorTypes.MESSAGE(7009, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("未知FMU类型%s。支持的类型为me（模型交换）、cs（协同仿真）和me_cs（模型交换与协同仿真）。"));
public constant ErrorTypes.Message FMU_EXPORT_NOT_SUPPORTED = ErrorTypes.MESSAGE(7010, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("不支持导出版本%s的FMU类型%s。支持的组合：版本1.0和2.0的me（模型交换），版本2.0的cs（协同仿真）和me_cs（模型交换与协同仿真）。"));
// FIGARO_ERROR added by Alexander Carlqvist
public constant ErrorTypes.Message FIGARO_ERROR = ErrorTypes.MESSAGE(7011, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.notrans("Figaro: %s."));
public constant ErrorTypes.Message SUSAN_NOTIFY = ErrorTypes.MESSAGE(7012, ErrorTypes.TRANSLATION(), ErrorTypes.NOTIFICATION(),
  Gettext.notrans("%s"));
public constant ErrorTypes.Message PDEModelica_ERROR = ErrorTypes.MESSAGE(7013, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("PDEModelica：%s"));
public constant ErrorTypes.Message TEMPLATE_ERROR_FUNC = ErrorTypes.MESSAGE(7014, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("模板错误：%s。"));
public constant ErrorTypes.Message FMU_EXPORT_NOT_SUPPORTED_CPP = ErrorTypes.MESSAGE(7015, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("Cpp目标不支持导出FMU类型%s。FMU将用于模型交换（me）。"));
public constant ErrorTypes.Message DEPRECATED_API_CALL = ErrorTypes.MESSAGE(7016, ErrorTypes.SCRIPTING(), ErrorTypes.WARNING(),
  Gettext.gettext("‘%s’已弃用。建议改用‘%s’。"));
public constant ErrorTypes.Message REDUNDANT_ALIAS_SET = ErrorTypes.MESSAGE(7017, ErrorTypes.SYMBOLIC(), ErrorTypes.WARNING(),
  Gettext.gettext("该模型包含别名冲突，这些变量存在冗余初始值和/或冲突的标称值。建议解决这些冲突，否则系统可能难以求解。To print the conflicting alias sets and the chosen candidates please use -d=aliasConflicts."));
public constant ErrorTypes.Message CONFLICTING_ALIAS_SET = ErrorTypes.MESSAGE(7018, ErrorTypes.SYMBOLIC(), ErrorTypes.ERROR(),
  Gettext.gettext("该模型包含具有冲突固定初始值的别名变量。必须解决这些冲突，否则初始系统将无法求解。 To print the conflicting alias sets and the chosen candidates please use -d=aliasConflicts."));
public constant ErrorTypes.Message PACKAGE_FILE_NOT_FOUND_ERROR = ErrorTypes.MESSAGE(7019, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("无法找到包定义文件。已查找\"{0}\"、\"{1}\"、\"{2}\"、\"{3}\"、\"{4}\"、\"{5}\"、\"{6}\"和\"{7}\"。"));
public constant ErrorTypes.Message UNABLE_TO_UNZIP_FILE = ErrorTypes.MESSAGE(7020, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("无法解压缩文件：%s。"));
public constant ErrorTypes.Message EXPECTED_ENCRYPTED_PACKAGE = ErrorTypes.MESSAGE(7021, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("期望带有.mol扩展名的加密包，实际得到的是：%s。"));
public constant ErrorTypes.Message SAVE_ENCRYPTED_CLASS_ERROR = ErrorTypes.MESSAGE(7022, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("无法保存加密类。加密类为只读。"));
public constant ErrorTypes.Message ACCESS_ENCRYPTED_PROTECTED_CONTENTS = ErrorTypes.MESSAGE(7023, ErrorTypes.SCRIPTING(), ErrorTypes.NOTIFICATION(),
  Gettext.gettext("无法访问加密和受保护的类内容。"));
public constant ErrorTypes.Message INVALID_NONLINEAR_JACOBIAN_COMPONENT = ErrorTypes.MESSAGE(7024, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("Jacobian%s包含非线性组件。这表明系统奇异或存在内部生成错误。"));
public constant ErrorTypes.Message DUPLICATE_VARIABLE_ERROR = ErrorTypes.MESSAGE(7025, ErrorTypes.TRANSLATION(), ErrorTypes.ERROR(),
  Gettext.gettext("重复元素：\n %s。"));
public constant ErrorTypes.Message ENCRYPTION_NOT_SUPPORTED = ErrorTypes.MESSAGE(7026, ErrorTypes.SCRIPTING(), ErrorTypes.ERROR(),
  Gettext.gettext("文件未找到：%s。"));

constant SourceInfo dummyInfo = SOURCEINFO("",false,0,0,0,0,0.0);

public function clearCurrentComponent
protected function dummy
  input output String str;
  input Integer i;
end dummy;
algorithm
  updateCurrentComponent(0, "", dummyInfo, dummy);
end clearCurrentComponent;

public function updateCurrentComponent<T> "Function: updateCurrentComponent
This function takes a String and set the global var to
which the current variable the compiler is working with."
  input T cpre; // Should be DAE.ComponentPrefix
  input String component;
  input SourceInfo info;
  input prefixToStr func;
  partial function prefixToStr<T>
    input String str;
    input T t;
    output String ostr;
  end prefixToStr;
protected
  Option<tuple<array<T>, array<String>, array<SourceInfo>, array<prefixToStr>>> tpl;
  array<T> apre;
  array<String> astr;
  array<SourceInfo> ainfo;
  array<prefixToStr> afunc;
algorithm
  tpl := getGlobalRoot(Global.currentInstVar);
  _ := match tpl
    case NONE() algorithm setGlobalRoot(Global.currentInstVar, SOME((arrayCreate(1,cpre),arrayCreate(1,component),arrayCreate(1,info),arrayCreate(1,func)))); then ();
    case SOME((apre,astr,ainfo,afunc))
      algorithm
        arrayUpdate(apre, 1, cpre);
        arrayUpdate(astr, 1, component);
        arrayUpdate(ainfo, 1, info);
        arrayUpdate(afunc, 1, func);
      then ();
  end match;
end updateCurrentComponent;

public function getCurrentComponent<T> "Gets the current component as a string."
  output String str;
  output Integer sline=0, scol=0, eline=0, ecol=0;
  output Boolean read_only=false;
  output String filename="";
protected
  Option<tuple<array<T>, array<String>, array<SourceInfo>, array<prefixToStr>>> tpl;
  array<T> apre;
  array<String> astr;
  array<SourceInfo> ainfo;
  array<prefixToStr> afunc;
  SourceInfo info;
  prefixToStr func;
  partial function prefixToStr<T>
    input String str;
    input T t;
    output String ostr;
  end prefixToStr;
algorithm
  tpl := getGlobalRoot(Global.currentInstVar);
  str := match tpl
    case NONE() then "";
    case SOME((apre,astr,ainfo,afunc))
      algorithm
        str := arrayGet(astr, 1);
        if str <> "" then
          func := arrayGet(afunc, 1);
          str := "Variable " + func(str,arrayGet(apre,1)) + ": ";
          info := arrayGet(ainfo, 1);
          sline := info.lineNumberStart;
          scol := info.columnNumberStart;
          eline := info.lineNumberEnd;
          ecol := info.columnNumberEnd;
          read_only := info.isReadOnly;
          filename := info.fileName;
        end if;
      then str;
  end match;
end getCurrentComponent;

public function addMessage "Implementation of Relations
  function: addMessage
  Adds a message given ID and tokens. The rest of the info
  is looked up in the message table."
  input ErrorTypes.Message inErrorMsg;
  input ErrorTypes.MessageTokens inMessageTokens;
protected
  ErrorTypes.MessageType msg_type;
  ErrorTypes.Severity severity;
  String str, msg_str, file;
  ErrorTypes.ErrorID error_id,sline,scol,eline,ecol;
  Boolean isReadOnly;
  Gettext.TranslatableContent msg;
algorithm
  if not Flags.getConfigBool(Flags.DEMO_MODE) then
    (str,sline,scol,eline,ecol,isReadOnly,file) := getCurrentComponent();
    //print(" adding message: " + intString(error_id) + "\n");
    ErrorTypes.MESSAGE(error_id, msg_type, severity, msg) := inErrorMsg;
    msg_str := Gettext.translateContent(msg);
    ErrorExt.addSourceMessage(error_id, msg_type, severity, sline, scol, eline, ecol, isReadOnly, Testsuite.friendly(file), str+msg_str, inMessageTokens);
    //print(" succ add " + msg_type_str + " " + severity_string + ",  " + msg + "\n");
  end if;
end addMessage;

public function addSourceMessage "
  Adds a message given ID, tokens and source file info.
  The rest of the info is looked up in the message table."
  input ErrorTypes.Message inErrorMsg;
  input ErrorTypes.MessageTokens inMessageTokens;
  input SourceInfo inInfo;
algorithm
  _ := match (inErrorMsg,inMessageTokens,inInfo)
    local
      ErrorTypes.MessageType msg_type;
      ErrorTypes.Severity severity;
      String msg_str,file;
      ErrorTypes.ErrorID error_id,sline,scol,eline,ecol;
      ErrorTypes.MessageTokens tokens;
      Boolean isReadOnly;
      Gettext.TranslatableContent msg;
    case (ErrorTypes.MESSAGE(error_id, msg_type, severity, msg), tokens,
        SOURCEINFO(fileName = file,isReadOnly = isReadOnly,
          lineNumberStart = sline, columnNumberStart = scol,
          lineNumberEnd = eline,columnNumberEnd = ecol))
      equation
        msg_str = Gettext.translateContent(msg);
        ErrorExt.addSourceMessage(error_id, msg_type, severity, sline, scol,
          eline, ecol, isReadOnly, Testsuite.friendly(file), msg_str, tokens);
      then ();
  end match;
end addSourceMessage;

function addSourceMessageAsError
  input ErrorTypes.Message msg;
  input ErrorTypes.MessageTokens tokens;
  input SourceInfo info;
protected
  ErrorTypes.Message m = msg;
algorithm
  m.severity := ErrorTypes.ERROR();
  addSourceMessage(m, tokens, info);
end addSourceMessageAsError;

function addStrictMessage
  input ErrorTypes.Message errorMsg;
  input ErrorTypes.MessageTokens tokens;
  input SourceInfo info;
protected
  ErrorTypes.Message msg = errorMsg;
algorithm
  if Flags.getConfigBool(Flags.STRICT) then
    msg.severity := ErrorTypes.ERROR();
    addSourceMessageAndFail(msg, tokens, info);
  else
    addSourceMessage(msg, tokens, info);
  end if;
end addStrictMessage;

public function addSourceMessageAndFail
  "Same as addSourceMessage, but fails after adding the error."
  input ErrorTypes.Message inErrorMsg;
  input ErrorTypes.MessageTokens inMessageTokens;
  input SourceInfo inInfo;
algorithm
  addSourceMessage(inErrorMsg, inMessageTokens, inInfo);
  fail();
end addSourceMessageAndFail;

public function addMultiSourceMessage
  "Adds an error message given the message, token and a list of file info. The
   the last file info in the list is used for the message itself, the rest of the
   file infos are used to print a trace of where the error came from."
  input ErrorTypes.Message inErrorMsg;
  input ErrorTypes.MessageTokens inMessageTokens;
  input list<SourceInfo> inInfo;
algorithm
  _ := match(inErrorMsg, inMessageTokens, inInfo)
    local
      SourceInfo info;
      list<SourceInfo> rest_info;

    // Only one info left, print out the message.
    case (_, _, {info})
      equation
        addSourceMessage(inErrorMsg, inMessageTokens, info);
      then
        ();

    // Multiple infos left, print a trace with the first info.
    case (_, _, info :: rest_info)
      equation
        if not listMember(info, rest_info) then
          addSourceMessage(ERROR_FROM_HERE, {}, info);
        end if;
        addMultiSourceMessage(inErrorMsg, inMessageTokens, rest_info);
      then
        ();

    // No infos given, print a sourceless error.
    case (_, _, {})
      equation
        addMessage(inErrorMsg, inMessageTokens);
      then
        ();

  end match;
end addMultiSourceMessage;

public function addMessageOrSourceMessage
"@author:adrpo
  Adds a message or a source message depending on the OPTIONAL source file info.
  If the source file info is not present a normal message is added.
  If the source file info is present a source message is added"
  input ErrorTypes.Message inErrorMsg;
  input ErrorTypes.MessageTokens inMessageTokens;
  input Option<SourceInfo> inInfoOpt;
algorithm
  _ := match (inErrorMsg, inMessageTokens, inInfoOpt)
    local
      SourceInfo info;

    // we DON'T have an info, add message
    case (_, _, NONE())
      equation
        addMessage(inErrorMsg, inMessageTokens);
      then ();

    // we have an info, add source message
    case (_, _, SOME(info))
      equation
        addSourceMessage(inErrorMsg, inMessageTokens, info);
      then ();
  end match;
end addMessageOrSourceMessage;

function addTotalMessage
  input ErrorTypes.TotalMessage message;
protected
  ErrorTypes.Message msg;
  SourceInfo info;
algorithm
  ErrorTypes.TOTALMESSAGE(msg = msg, info = info) := message;
  addSourceMessage(msg, {}, info);
end addTotalMessage;

function addTotalMessages
  input list<ErrorTypes.TotalMessage> messages;
algorithm
  for msg in messages loop
    addTotalMessage(msg);
  end for;
end addTotalMessages;

public function printMessagesStr "Relations for pretty printing.
  function: printMessagesStr
  Prints messages to a string."
  input Boolean warningsAsErrors = false;
  output String res;
algorithm
  res := ErrorExt.printMessagesStr(warningsAsErrors);
end printMessagesStr;

public function printErrorsNoWarning "
  Prints errors only to a string.
"
  output String res;
algorithm
  res := ErrorExt.printErrorsNoWarning();
end printErrorsNoWarning;

public function printMessagesStrLst "Returns all messages as a list of strings, one for each message."
  output list<String> outStringLst;
algorithm
  outStringLst := match ()
    case () then {"Not impl. yet"};
  end match;
end printMessagesStrLst;

public function printMessagesStrLstType " Returns all messages as a list of strings, one for each message.
   Filters out messages of certain type."
  input ErrorTypes.MessageType inMessageType;
  output list<String> outStringLst;
algorithm
  outStringLst := match (inMessageType)
    case (_) then {"Not impl. yet"};
  end match;
end printMessagesStrLstType;

public function printMessagesStrLstSeverity "Returns all messages as a list of strings, one for each message.
  Filters out messages of certain severity"
  input ErrorTypes.Severity inSeverity;
  output list<String> outStringLst;
algorithm
  outStringLst := match (inSeverity)
    case (_) then {"Not impl. yet"};
  end match;
end printMessagesStrLstSeverity;

public function clearMessages "clears the message buffer"
algorithm
  ErrorExt.clearMessages();
end clearMessages;

public function getNumMessages "Returns the number of messages in the message queue"
  output Integer num;
algorithm
  num := ErrorExt.getNumMessages();
end getNumMessages;

public function getNumErrorMessages "Returns the number of messages with severity 'Error' in the message queue "
  output Integer num;
algorithm
  num := ErrorExt.getNumErrorMessages();
end getNumErrorMessages;

public function getMessages "
  Relations for interactive comm. These returns the messages as an array
  of strings, suitable for sending to clients like model editor, MDT, etc.

  Return all messages in a matrix format, vector of strings for each
  message, written out as a string."
  output list<ErrorTypes.TotalMessage> res;
algorithm
  res := ErrorExt.getMessages();
end getMessages;

public function getMessagesStrType "
  Return all messages in a matrix format, vector of strings for each
  message, written out as a string.
  Filtered by a specific MessageType."
  input ErrorTypes.MessageType inMessageType;
  output String outString;
algorithm
  outString := "not impl yet.";
end getMessagesStrType;

public function getMessagesStrSeverity "
  Return all messages in a matrix format, vector of strings for each
  message, written out as a string.
  Filtered by a specific MessageType."
  input ErrorTypes.Severity inSeverity;
  output String outString;
algorithm
  outString := "not impl yet.";
end getMessagesStrSeverity;

public function messageTypeStr "
  Converts a MessageType to a string."
  input ErrorTypes.MessageType inMessageType;
  output String outString;
algorithm
  outString := match(inMessageType)
    case (ErrorTypes.SYNTAX()) then "SYNTAX";
    case (ErrorTypes.GRAMMAR()) then "GRAMMAR";
    case (ErrorTypes.TRANSLATION()) then "TRANSLATION";
    case (ErrorTypes.SYMBOLIC()) then "SYMBOLIC";
    case (ErrorTypes.SIMULATION()) then "SIMULATION";
    case (ErrorTypes.SCRIPTING()) then "SCRIPTING";
  end match;
end messageTypeStr;

public function severityStr "
  Converts a Severity to a string."
  input ErrorTypes.Severity inSeverity;
  output String outString;
algorithm
  outString := match(inSeverity)
    case (ErrorTypes.INTERNAL()) then "Internal error";
    case (ErrorTypes.ERROR()) then "Error";
    case (ErrorTypes.WARNING()) then "Warning";
    case (ErrorTypes.NOTIFICATION()) then "Notification";
  end match;
end severityStr;

public function infoStr "
  Converts an SourceInfo into a string ready to be used in error messages.
  Format is [filename:line start:column start-line end:column end]"
  input SourceInfo info;
  output String str;
algorithm
  str := match(info)
    local
      String filename, info_str;
      Integer line_start, line_end, col_start, col_end;
    case (SOURCEINFO(fileName = filename, lineNumberStart = line_start,
        columnNumberStart = col_start, lineNumberEnd = line_end, columnNumberEnd = col_end))
        equation
          info_str = "[" + Testsuite.friendly(filename) + ":" +
                     intString(line_start) + ":" + intString(col_start) + "-" +
                     intString(line_end) + ":" + intString(col_end) + "]";
      then info_str;
  end match;
end infoStr;

public function assertion "
  Used to make compiler-internal assertions. These messages are not meant
  to be shown to a user, but rather to show internal error messages."
  input Boolean b;
  input String message;
  input SourceInfo info;
algorithm
  _ := match (b,message,info)
    case (true, _, _) then ();
    else equation
      addSourceMessage(INTERNAL_ERROR, {message}, info);
    then fail();
  end match;
end assertion;

public function assertionOrAddSourceMessage "
  Used to make assertions. These messages are meant to be shown to a user when
  the condition is true. If the Error-level of the message is Error, this function
  fails."
  input Boolean inCond;
  input ErrorTypes.Message inErrorMsg;
  input ErrorTypes.MessageTokens inMessageTokens;
  input SourceInfo inInfo;
algorithm
  _ := match (inCond, inErrorMsg, inMessageTokens, inInfo)
    case (true, _, _, _) then ();
    else equation
      addSourceMessage(inErrorMsg, inMessageTokens, inInfo);
      failOnErrorMsg(inErrorMsg);
    then ();
  end match;
end assertionOrAddSourceMessage;

protected function failOnErrorMsg
  input ErrorTypes.Message inMessage;
algorithm
  _ := match(inMessage)
    case ErrorTypes.MESSAGE(severity=ErrorTypes.ERROR()) then fail();
    else ();
  end match;
end failOnErrorMsg;

public function addCompilerError "
  Used to make a compiler warning"
  input String message;
algorithm
  addMessage(COMPILER_ERROR, {message});
end addCompilerError;

public function addCompilerWarning "
  Used to make a compiler warning"
  input String message;
algorithm
  addMessage(COMPILER_WARNING, {message});
end addCompilerWarning;

public function addCompilerNotification "
  Used to make a compiler notification"
  input String message;
algorithm
  addMessage(COMPILER_NOTIFICATION, {message});
end addCompilerNotification;

public function addInternalError "
  Used to make an internal error"
  input String message;
  input SourceInfo info;
protected
  String filename;
algorithm
  if Testsuite.isRunning() then
    SOURCEINFO(fileName=filename):=info;
    addSourceMessage(INTERNAL_ERROR, {message}, SOURCEINFO(filename,false,0,0,0,0,0));
  else
    addSourceMessage(INTERNAL_ERROR, {message}, info);
  end if;
end addInternalError;

public function terminateError
  "Prints out a message and terminates the execution."
  input String message;
  input SourceInfo info;
algorithm
  ErrorExt.addSourceMessage(0, ErrorTypes.TRANSLATION(), ErrorTypes.INTERNAL(),
    info.lineNumberStart, info.columnNumberStart,
    info.lineNumberEnd, info.columnNumberEnd, info.isReadOnly,
    info.fileName, "%s", {message});
  print(ErrorExt.printMessagesStr());
  System.exit(-1);
end terminateError;

annotation(__OpenModelica_Interface="util");
end Error;
