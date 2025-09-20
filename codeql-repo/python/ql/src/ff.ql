/**
 * @kind problem
 * @id py/findFunction
 * @name findFunction
 * @description none
 * @problem.severity warning
 * @precision high
 */

import python

from Function f
where 
    f.getName() = "create_and_write_file"
select f, "FIND!!!"